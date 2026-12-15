;;;; libcore.lisp - Java classes of libcore, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Llibcore/io/Memory;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "libcore/io/Memory.java")
(defjava-field "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;" :type :jobject :access (:private :static :final))
(defjava-field "Llibcore/io/Memory;" "BIG" "Z" :type :jboolean :access (:private :static :final))
(defjava "Llibcore/io/Memory;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Llibcore/io/Memory;" "peekByte" "(J)B" :ret :jbyte :args
  ((address :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;")
        "Lsun/misc/Unsafe;"
        "getByte"
        "(J)B"
        address))))
(defjava "Llibcore/io/Memory;" "pokeByte" "(JB)V" :ret :void :args
  ((address :jlong) (value :jbyte))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;")
      "Lsun/misc/Unsafe;"
      "putByte"
      "(JB)V"
      address
      value)))
(defjava "Llibcore/io/Memory;" "peekShort" "(JZ)S" :ret :jshort :args
  ((address :jlong) (swap :jboolean))
  :access (:public :static)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;") "Lsun/misc/Unsafe;" "getShort" "(J)S" address)))
      (return-from method
        (if (dex-if-nez swap) (dex-invoke-static "Ljava/lang/Short;" "reverseBytes" "(S)S" v) v)))))
(defjava "Llibcore/io/Memory;" "peekInt" "(JZ)I" :ret :jint :args
  ((address :jlong) (swap :jboolean))
  :access (:public :static)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;") "Lsun/misc/Unsafe;" "getInt" "(J)I" address)))
      (return-from method
        (if (dex-if-nez swap) (dex-invoke-static "Ljava/lang/Integer;" "reverseBytes" "(I)I" v) v)))))
(defjava "Llibcore/io/Memory;" "peekLong" "(JZ)J" :ret :jlong :args
  ((address :jlong) (swap :jboolean))
  :access (:public :static)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;") "Lsun/misc/Unsafe;" "getLong" "(J)J" address)))
      (return-from method
        (if (dex-if-nez swap) (dex-invoke-static "Ljava/lang/Long;" "reverseBytes" "(J)J" v) v)))))
(defjava "Llibcore/io/Memory;" "pokeShort" "(JSZ)V" :ret :void :args
  ((address :jlong) (value :jshort) (swap :jboolean))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;")
      "Lsun/misc/Unsafe;"
      "putShort"
      "(JS)V"
      address
      (if (dex-if-nez swap) (dex-invoke-static "Ljava/lang/Short;" "reverseBytes" "(S)S" value) value))))
(defjava "Llibcore/io/Memory;" "pokeInt" "(JIZ)V" :ret :void :args
  ((address :jlong) (value :jint) (swap :jboolean))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;")
      "Lsun/misc/Unsafe;"
      "putInt"
      "(JI)V"
      address
      (if (dex-if-nez swap) (dex-invoke-static "Ljava/lang/Integer;" "reverseBytes" "(I)I" value) value))))
(defjava "Llibcore/io/Memory;" "pokeLong" "(JJZ)V" :ret :void :args
  ((address :jlong) (value :jlong) (swap :jboolean))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;")
      "Lsun/misc/Unsafe;"
      "putLong"
      "(JJ)V"
      address
      (if (dex-if-nez swap) (dex-invoke-static "Ljava/lang/Long;" "reverseBytes" "(J)J" value) value))))
(defjava "Llibcore/io/Memory;" "peekByteArray" "(J[BII)V" :ret :void :args
  ((address :jlong) (dst :jarray) (offset :jint) (count :jint))
  :access (:public :static)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i count) (return-from break-1))
          (block continue-2
            (let*
              ((%array-3 dst) (%index-4 (dex-add-int offset i)))
              (dex-aput-byte %array-3 %index-4
                (dex-invoke-virtual
                  (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;")
                  "Lsun/misc/Unsafe;"
                  "getByte"
                  "(J)B"
                  (dex-add-long address (dex-int-to-long i))))))
          (setq i (dex-add-int i 1)))))))
(defjava "Llibcore/io/Memory;" "pokeByteArray" "(J[BII)V" :ret :void :args
  ((address :jlong) (src :jarray) (offset :jint) (count :jint))
  :access (:public :static)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i count) (return-from break-1))
          (block continue-2
            (dex-invoke-virtual
              (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;")
              "Lsun/misc/Unsafe;"
              "putByte"
              "(JB)V"
              (dex-add-long address (dex-int-to-long i))
              (dex-aget-byte src (dex-add-int offset i))))
          (setq i (dex-add-int i 1)))))))
(defjava "Llibcore/io/Memory;" "swapped" "(Ljava/nio/ByteOrder;)Z" :ret :jboolean :args
  ((order :jobject))
  :access (:private :static)
  (block method
    (return-from method
      (b2i
        (dex-if-ne
          (b2i (dex-if-eq order (dex-sget-object "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;")))
          (dex-sget-boolean "Llibcore/io/Memory;" "BIG" "Z"))))))
(defjava "Llibcore/io/Memory;" "peekShort" "([BILjava/nio/ByteOrder;)S" :ret :jshort :args
  ((src :jarray) (offset :jint) (order :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (dex-if-eq order (dex-sget-object "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;"))
        (dex-int-to-short
          (dex-or-int
            (dex-shl-int (dex-aget-byte src offset) 8)
            (dex-and-int (dex-aget-byte src (dex-add-int offset 1)) 255)))
        (dex-int-to-short
          (dex-or-int
            (dex-shl-int (dex-aget-byte src (dex-add-int offset 1)) 8)
            (dex-and-int (dex-aget-byte src offset) 255)))))))
(defjava "Llibcore/io/Memory;" "peekInt" "([BILjava/nio/ByteOrder;)I" :ret :jint :args
  ((src :jarray) (offset :jint) (order :jobject))
  :access (:public :static)
  (block method
    (let
      ((v 0))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless (dex-if-lt i 4) (return-from break-1))
            (block continue-2
              (setq v
                (dex-or-int v
                  (dex-shl-int
                    (dex-and-int
                      (dex-aget-byte src
                        (dex-add-int offset
                          (if
                            (dex-if-eq order
                              (dex-sget-object "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;"))
                            (dex-sub-int 3 i)
                            i)))
                      255)
                    (dex-mul-int 8 i)))))
            (setq i (dex-add-int i 1)))))
      (return-from method v))))
(defjava "Llibcore/io/Memory;" "peekLong" "([BILjava/nio/ByteOrder;)J" :ret :jlong :args
  ((src :jarray) (offset :jint) (order :jobject))
  :access (:public :static)
  (block method
    (let
      ((v (dex-int-to-long 0)))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless (dex-if-lt i 8) (return-from break-1))
            (block continue-2
              (setq v
                (dex-or-long v
                  (dex-shl-long
                    (dex-and-long
                      (dex-int-to-long
                        (dex-aget-byte src
                          (dex-add-int offset
                            (if
                              (dex-if-eq order
                                (dex-sget-object "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;"))
                              (dex-sub-int 7 i)
                              i))))
                      255)
                    (dex-mul-int 8 i)))))
            (setq i (dex-add-int i 1)))))
      (return-from method v))))
(defjava "Llibcore/io/Memory;" "pokeShort" "([BISLjava/nio/ByteOrder;)V" :ret :void :args
  ((dst :jarray) (offset :jint) (value :jshort) (order :jobject))
  :access (:public :static)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i 2) (return-from break-1))
          (block continue-2
            (let*
              ((%array-3 dst)
                (%index-4
                  (dex-add-int offset
                    (if
                      (dex-if-eq order
                        (dex-sget-object "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;"))
                      (dex-sub-int 1 i)
                      i))))
              (dex-aput-byte %array-3 %index-4 (dex-int-to-byte (dex-shr-int value (dex-mul-int 8 i))))))
          (setq i (dex-add-int i 1)))))))
(defjava "Llibcore/io/Memory;" "pokeInt" "([BIILjava/nio/ByteOrder;)V" :ret :void :args
  ((dst :jarray) (offset :jint) (value :jint) (order :jobject))
  :access (:public :static)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i 4) (return-from break-1))
          (block continue-2
            (let*
              ((%array-3 dst)
                (%index-4
                  (dex-add-int offset
                    (if
                      (dex-if-eq order
                        (dex-sget-object "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;"))
                      (dex-sub-int 3 i)
                      i))))
              (dex-aput-byte %array-3 %index-4 (dex-int-to-byte (dex-shr-int value (dex-mul-int 8 i))))))
          (setq i (dex-add-int i 1)))))))
(defjava "Llibcore/io/Memory;" "pokeLong" "([BIJLjava/nio/ByteOrder;)V" :ret :void :args
  ((dst :jarray) (offset :jint) (value :jlong) (order :jobject))
  :access (:public :static)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i 8) (return-from break-1))
          (block continue-2
            (let*
              ((%array-3 dst)
                (%index-4
                  (dex-add-int offset
                    (if
                      (dex-if-eq order
                        (dex-sget-object "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;"))
                      (dex-sub-int 7 i)
                      i))))
              (dex-aput-byte %array-3 %index-4
                (dex-int-to-byte (dex-long-to-int (dex-shr-long value (dex-mul-int 8 i)))))))
          (setq i (dex-add-int i 1)))))))
(defjava "Llibcore/io/Memory;" "memmove" "(Ljava/lang/Object;ILjava/lang/Object;IJ)V" :ret :void :args
  ((dst-object :jobject) (dst-offset :jint) (src-object :jobject) (src-offset :jint) (byte-count :jlong))
  :access (:public :static)
  (block method
    (let
      ((db (dex-int-to-long (dex-invoke-virtual (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;") "Lsun/misc/Unsafe;" "arrayBaseOffset" "(Ljava/lang/Class;)I" (dex-invoke-virtual dst-object "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")))))
      (let
        ((sb (dex-int-to-long (dex-invoke-virtual (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;") "Lsun/misc/Unsafe;" "arrayBaseOffset" "(Ljava/lang/Class;)I" (dex-invoke-virtual src-object "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")))))
        (dex-invoke-virtual
          (dex-sget-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;")
          "Lsun/misc/Unsafe;"
          "copyMemory"
          "(Ljava/lang/Object;JLjava/lang/Object;JJ)V"
          src-object
          (dex-add-long sb (dex-int-to-long src-offset))
          dst-object
          (dex-add-long db (dex-int-to-long dst-offset))
          byte-count)))))
(defjava "Llibcore/io/Memory;" "unused" "(Ljava/nio/ByteOrder;)Z" :ret :jboolean :args
  ((order :jobject))
  :access (:private :static)
  (block method
    (return-from method (dex-invoke-static "Llibcore/io/Memory;" "swapped" "(Ljava/nio/ByteOrder;)Z" order))))
(defjava "Llibcore/io/Memory;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-boolean "Llibcore/io/Memory;" "BIG" "Z"
      (b2i
        (dex-if-eq
          (dex-invoke-static "Ljava/nio/ByteOrder;" "nativeOrder" "()Ljava/nio/ByteOrder;")
          (dex-sget-object "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;"))))
    (dex-try
      (let
        ((f (dex-invoke-virtual (dex-const-class "Lsun/misc/Unsafe;") "Ljava/lang/Class;" "getDeclaredField" "(Ljava/lang/String;)Ljava/lang/reflect/Field;" (dex-const-string "theUnsafe"))))
        (dex-invoke-virtual f "Ljava/lang/reflect/Field;" "setAccessible" "(Z)V" 1)
        (dex-sput-object "Llibcore/io/Memory;" "U" "Lsun/misc/Unsafe;"
          (dex-check-cast "Lsun/misc/Unsafe;"
            (dex-invoke-virtual f "Ljava/lang/reflect/Field;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" 0))))
      (:catch
        ("Ljava/lang/ReflectiveOperationException;")
        e
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/ExceptionInInitializerError;")))
            (dex-invoke-direct %new-1 "Ljava/lang/ExceptionInInitializerError;" "<init>"
              "(Ljava/lang/Throwable;)V"
              e)
            %new-1))))))
