;;;; sun.lisp - Java classes of sun, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Lsun/misc/Unsafe;" :foreign 1)
(defjava-todo "Lsun/misc/Unsafe;" "arrayBaseOffset" "(Ljava/lang/Class;)I" :ret :jint :args ((a0 :jclass)))
(defjava-todo "Lsun/misc/Unsafe;" "copyMemory" "(Ljava/lang/Object;JLjava/lang/Object;JJ)V" :ret :void :args
  ((a0 :jobject) (a1 :jlong) (a2 :jobject) (a3 :jlong) (a4 :jlong)))
(defjava-todo "Lsun/misc/Unsafe;" "getByte" "(J)B" :ret :jbyte :args ((a0 :jlong)))
(defjava-todo "Lsun/misc/Unsafe;" "getInt" "(J)I" :ret :jint :args ((a0 :jlong)))
(defjava-todo "Lsun/misc/Unsafe;" "getLong" "(J)J" :ret :jlong :args ((a0 :jlong)))
(defjava-todo "Lsun/misc/Unsafe;" "getShort" "(J)S" :ret :jshort :args ((a0 :jlong)))
(defjava-todo "Lsun/misc/Unsafe;" "putByte" "(JB)V" :ret :void :args ((a0 :jlong) (a1 :jbyte)))
(defjava-todo "Lsun/misc/Unsafe;" "putInt" "(JI)V" :ret :void :args ((a0 :jlong) (a1 :jint)))
(defjava-todo "Lsun/misc/Unsafe;" "putLong" "(JJ)V" :ret :void :args ((a0 :jlong) (a1 :jlong)))
(defjava-todo "Lsun/misc/Unsafe;" "putShort" "(JS)V" :ret :void :args ((a0 :jlong) (a1 :jshort)))
