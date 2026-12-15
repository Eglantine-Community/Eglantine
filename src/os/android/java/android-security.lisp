;;;; android-security.lisp - Java classes of android-security, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/security/NetworkSecurityPolicy;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/security/NetworkSecurityPolicy.java")
(defjava-field "Landroid/security/NetworkSecurityPolicy;" "INSTANCE" "Landroid/security/NetworkSecurityPolicy;"
  :type :jobject
  :access (:private :static :final))
(defjava "Landroid/security/NetworkSecurityPolicy;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/security/NetworkSecurityPolicy;" "getInstance" "()Landroid/security/NetworkSecurityPolicy;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/security/NetworkSecurityPolicy;" "INSTANCE"
        "Landroid/security/NetworkSecurityPolicy;"))))
(defjava "Landroid/security/NetworkSecurityPolicy;" "isCleartextTrafficPermitted" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((app (dex-iget-object (dex-invoke-static "Lsnx/android/app/Package;" "get" "()Lsnx/android/app/Package;") "Lsnx/android/app/Package;" "application" "Landroid/content/pm/ApplicationInfo;")))
      (return-from method
        (b2i
          (or
            (dex-if-nez
              (dex-and-int
                (dex-iget app "Landroid/content/pm/ApplicationInfo;" "flags" "I")
                (dex-sget "Landroid/content/pm/ApplicationInfo;" "FLAG_USES_CLEARTEXT_TRAFFIC" "I")))
            (dex-if-lt (dex-iget app "Landroid/content/pm/ApplicationInfo;" "targetSdkVersion" "I") 28)))))))
(defjava "Landroid/security/NetworkSecurityPolicy;" "isCleartextTrafficPermitted" "(Ljava/lang/String;)Z" :ret
  :jboolean :args
  ((hostname :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/security/NetworkSecurityPolicy;" "isCleartextTrafficPermitted" "()Z"))))
(defjava "Landroid/security/NetworkSecurityPolicy;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/security/NetworkSecurityPolicy;" "INSTANCE"
      "Landroid/security/NetworkSecurityPolicy;"
      (let
        ((%new-1 (dex-new-instance "Landroid/security/NetworkSecurityPolicy;")))
        (dex-invoke-direct %new-1 "Landroid/security/NetworkSecurityPolicy;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/security/keystore/KeyGenParameterSpec;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/security/spec/AlgorithmParameterSpec;")
  :access (:public :final)
  :source "android/security/keystore/KeyGenParameterSpec.java")
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "alias" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "purposes" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "keySize" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "authValiditySeconds" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "blockModes" "[Ljava/lang/String;" :type
  :jarray :access
  (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "encryptionPaddings" "[Ljava/lang/String;"
  :type :jarray
  :access (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "authRequired" "Z" :type :jboolean :access
  (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "strongBox" "Z" :type :jboolean :access
  (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "subject"
  "Ljavax/security/auth/x500/X500Principal;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "serial" "Ljava/math/BigInteger;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "notBefore" "Ljava/util/Date;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec;" "notAfter" "Ljava/util/Date;" :type :jobject
  :access (:private :final))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "<init>"
  "(Landroid/security/keystore/KeyGenParameterSpec$Builder;)V"
  :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec;" "alias" "Ljava/lang/String;"
      (dex-iget-object b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "alias" "Ljava/lang/String;"))
    (dex-iput this "Landroid/security/keystore/KeyGenParameterSpec;" "purposes" "I"
      (dex-iget b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "purposes" "I"))
    (dex-iput this "Landroid/security/keystore/KeyGenParameterSpec;" "keySize" "I"
      (dex-iget b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "keySize" "I"))
    (dex-iput this "Landroid/security/keystore/KeyGenParameterSpec;" "authValiditySeconds" "I"
      (dex-iget b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "authValiditySeconds" "I"))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec;" "blockModes" "[Ljava/lang/String;"
      (dex-check-cast "[Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "blockModes"
            "[Ljava/lang/String;")
          "[Ljava/lang/String;"
          "clone"
          "()Ljava/lang/Object;")))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec;" "encryptionPaddings"
      "[Ljava/lang/String;"
      (dex-check-cast "[Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "encryptionPaddings"
            "[Ljava/lang/String;")
          "[Ljava/lang/String;"
          "clone"
          "()Ljava/lang/Object;")))
    (dex-iput-boolean this "Landroid/security/keystore/KeyGenParameterSpec;" "authRequired" "Z"
      (dex-iget-boolean b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "authRequired" "Z"))
    (dex-iput-boolean this "Landroid/security/keystore/KeyGenParameterSpec;" "strongBox" "Z"
      (dex-iget-boolean b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "strongBox" "Z"))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec;" "subject"
      "Ljavax/security/auth/x500/X500Principal;"
      (dex-iget-object b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "subject"
        "Ljavax/security/auth/x500/X500Principal;"))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec;" "serial" "Ljava/math/BigInteger;"
      (dex-iget-object b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "serial"
        "Ljava/math/BigInteger;"))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec;" "notBefore" "Ljava/util/Date;"
      (dex-iget-object b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "notBefore"
        "Ljava/util/Date;"))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec;" "notAfter" "Ljava/util/Date;"
      (dex-iget-object b "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "notAfter"
        "Ljava/util/Date;"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getKeystoreAlias" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/security/keystore/KeyGenParameterSpec;" "alias" "Ljava/lang/String;"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getPurposes" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/security/keystore/KeyGenParameterSpec;" "purposes" "I"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getKeySize" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/security/keystore/KeyGenParameterSpec;" "keySize" "I"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getBlockModes" "()[Ljava/lang/String;" :ret :jarray
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/security/keystore/KeyGenParameterSpec;" "blockModes"
            "[Ljava/lang/String;")
          "[Ljava/lang/String;"
          "clone"
          "()Ljava/lang/Object;")))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getEncryptionPaddings" "()[Ljava/lang/String;" :ret
  :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/security/keystore/KeyGenParameterSpec;" "encryptionPaddings"
            "[Ljava/lang/String;")
          "[Ljava/lang/String;"
          "clone"
          "()Ljava/lang/Object;")))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "isUserAuthenticationRequired" "()Z" :ret :jboolean
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/security/keystore/KeyGenParameterSpec;" "authRequired" "Z"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getUserAuthenticationValidityDurationSeconds" "()I"
  :ret :jint
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget this "Landroid/security/keystore/KeyGenParameterSpec;" "authValiditySeconds" "I"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "isStrongBoxBacked" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/security/keystore/KeyGenParameterSpec;" "strongBox" "Z"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getCertificateSubject"
  "()Ljavax/security/auth/x500/X500Principal;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/security/keystore/KeyGenParameterSpec;" "subject"
        "Ljavax/security/auth/x500/X500Principal;"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getCertificateSerialNumber"
  "()Ljava/math/BigInteger;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/security/keystore/KeyGenParameterSpec;" "serial" "Ljava/math/BigInteger;"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getCertificateNotBefore" "()Ljava/util/Date;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/security/keystore/KeyGenParameterSpec;" "notBefore" "Ljava/util/Date;"))))
(defjava "Landroid/security/keystore/KeyGenParameterSpec;" "getCertificateNotAfter" "()Ljava/util/Date;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/security/keystore/KeyGenParameterSpec;" "notAfter" "Ljava/util/Date;"))))
(defjava-class "Landroid/security/keystore/KeyGenParameterSpec$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/security/keystore/KeyGenParameterSpec.java"
  :outer "Landroid/security/keystore/KeyGenParameterSpec;")
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "alias" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "purposes" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "keySize" "I" :type :jint :access
  (:private))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "authValiditySeconds" "I" :type :jint
  :access (:private))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "blockModes" "[Ljava/lang/String;"
  :type :jarray
  :access (:private))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "encryptionPaddings"
  "[Ljava/lang/String;"
  :type :jarray
  :access (:private))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "authRequired" "Z" :type :jboolean
  :access (:private))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "strongBox" "Z" :type :jboolean
  :access (:private))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "subject"
  "Ljavax/security/auth/x500/X500Principal;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "serial" "Ljava/math/BigInteger;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "notBefore" "Ljava/util/Date;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "notAfter" "Ljava/util/Date;" :type
  :jobject :access
  (:private))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "<init>" "(Ljava/lang/String;I)V" :ret :void
  :args ((keystore-alias :jstring) (purposes :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "keySize" "I" -1)
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "blockModes"
      "[Ljava/lang/String;"
      (dex-new-array "[Ljava/lang/String;" 0))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "encryptionPaddings"
      "[Ljava/lang/String;"
      (dex-new-array "[Ljava/lang/String;" 0))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "subject"
      "Ljavax/security/auth/x500/X500Principal;"
      (let
        ((%new-1 (dex-new-instance "Ljavax/security/auth/x500/X500Principal;")))
        (dex-invoke-direct %new-1 "Ljavax/security/auth/x500/X500Principal;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "CN=fake"))
        %new-1))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "serial"
      "Ljava/math/BigInteger;"
      (dex-sget-object "Ljava/math/BigInteger;" "ONE" "Ljava/math/BigInteger;"))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "notBefore"
      "Ljava/util/Date;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/Date;")))
        (dex-invoke-direct %new-2 "Ljava/util/Date;" "<init>" "(J)V" (dex-int-to-long 0))
        %new-2))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "notAfter"
      "Ljava/util/Date;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/Date;")))
        (dex-invoke-direct %new-3 "Ljava/util/Date;" "<init>" "(J)V" 2461449600000)
        %new-3))
    (when
      (dex-if-eqz keystore-alias)
      (dex-throw
        (let
          ((%new-4 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-4 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "keystoreAlias == null"))
          %new-4)))
    (when
      (dex-if-nez (dex-invoke-virtual keystore-alias "Ljava/lang/String;" "isEmpty" "()Z"))
      (dex-throw
        (let
          ((%new-5 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-5 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "keystoreAlias must not be empty"))
          %new-5)))
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "alias"
      "Ljava/lang/String;"
      keystore-alias)
    (dex-iput this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "purposes" "I" purposes)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "setKeySize"
  "(I)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((key-size :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "keySize" "I" key-size)
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "setBlockModes"
  "([Ljava/lang/String;)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((block-modes :jarray))
  :access (:public :varargs)
  (block method
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "blockModes"
      "[Ljava/lang/String;"
      (if
        (dex-if-nez block-modes)
        (dex-check-cast "[Ljava/lang/String;"
          (dex-invoke-virtual block-modes "[Ljava/lang/String;" "clone" "()Ljava/lang/Object;"))
        (dex-new-array "[Ljava/lang/String;" 0)))
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "setEncryptionPaddings"
  "([Ljava/lang/String;)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((paddings :jarray))
  :access (:public :varargs)
  (block method
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "encryptionPaddings"
      "[Ljava/lang/String;"
      (if
        (dex-if-nez paddings)
        (dex-check-cast "[Ljava/lang/String;"
          (dex-invoke-virtual paddings "[Ljava/lang/String;" "clone" "()Ljava/lang/Object;"))
        (dex-new-array "[Ljava/lang/String;" 0)))
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "setUserAuthenticationRequired"
  "(Z)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((required :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "authRequired" "Z"
      required)
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  "setUserAuthenticationValidityDurationSeconds"
  "(I)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((seconds :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "authValiditySeconds" "I" seconds)
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "setIsStrongBoxBacked"
  "(Z)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((is-strong-box-backed :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "strongBox" "Z"
      is-strong-box-backed)
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "setCertificateSubject"
  "(Ljavax/security/auth/x500/X500Principal;)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((subject :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "subject"
      "Ljavax/security/auth/x500/X500Principal;"
      subject)
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "setCertificateSerialNumber"
  "(Ljava/math/BigInteger;)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((serial-number :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "serial"
      "Ljava/math/BigInteger;"
      serial-number)
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "setCertificateNotBefore"
  "(Ljava/util/Date;)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((date :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "notBefore"
      "Ljava/util/Date;"
      date)
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "setCertificateNotAfter"
  "(Ljava/util/Date;)Landroid/security/keystore/KeyGenParameterSpec$Builder;"
  :ret :jobject
  :args ((date :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "notAfter"
      "Ljava/util/Date;"
      date)
    (return-from method this)))
(defjava "Landroid/security/keystore/KeyGenParameterSpec$Builder;" "build"
  "()Landroid/security/keystore/KeyGenParameterSpec;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/security/keystore/KeyGenParameterSpec;")))
        (dex-invoke-direct %new-1 "Landroid/security/keystore/KeyGenParameterSpec;" "<init>"
          "(Landroid/security/keystore/KeyGenParameterSpec$Builder;)V"
          this)
        %new-1))))
