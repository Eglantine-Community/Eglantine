;;;; java.lisp - Java classes of java, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Ljava/io/BufferedWriter;" :foreign 1)
(defjava-todo "Ljava/io/BufferedWriter;" "<init>" "(Ljava/io/Writer;)V" :ret :void :args ((a0 :jobject)))
(defjava-class "Ljava/io/ByteArrayInputStream;" :foreign 1)
(defjava-todo "Ljava/io/ByteArrayInputStream;" "<init>" "([B)V" :ret :void :args ((a0 :jarray)))
(defjava-todo "Ljava/io/ByteArrayInputStream;" "<init>" "([BII)V" :ret :void :args
  ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-class "Ljava/io/ByteArrayOutputStream;" :foreign 1)
(defjava-todo "Ljava/io/ByteArrayOutputStream;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/ByteArrayOutputStream;" "size" "()I" :ret :jint :args ())
(defjava-todo "Ljava/io/ByteArrayOutputStream;" "toByteArray" "()[B" :ret :jarray :args ())
(defjava-todo "Ljava/io/ByteArrayOutputStream;" "toString" "(Ljava/nio/charset/Charset;)Ljava/lang/String;"
  :ret :jstring
  :args ((a0 :jobject)))
(defjava-todo "Ljava/io/ByteArrayOutputStream;" "write" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/io/ByteArrayOutputStream;" "write" "([BII)V" :ret :void :args
  ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/io/ByteArrayOutputStream;" "writeTo" "(Ljava/io/OutputStream;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/io/EOFException;" :foreign 1)
(defjava-todo "Ljava/io/EOFException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-class "Ljava/io/File;" :foreign 1)
(defjava-field "Ljava/io/File;" "pathSeparator" "Ljava/lang/String;" :type :jstring)
(defjava-field "Ljava/io/File;" "separatorChar" "C" :type :jchar)
(defjava-todo "Ljava/io/File;" "<init>" "(Ljava/io/File;Ljava/lang/String;)V" :ret :void :args
  ((a0 :jobject) (a1 :jstring)))
(defjava-todo "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/io/File;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring) (a1 :jstring)))
(defjava-todo "Ljava/io/File;" "canRead" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/io/File;" "createNewFile" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/io/File;" "delete" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/io/File;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/io/File;" "exists" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/io/File;" "getAbsoluteFile" "()Ljava/io/File;" :ret :jobject :args ())
(defjava-todo "Ljava/io/File;" "getAbsolutePath" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/io/File;" "getFreeSpace" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/io/File;" "getName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/io/File;" "getParentFile" "()Ljava/io/File;" :ret :jobject :args ())
(defjava-todo "Ljava/io/File;" "getPath" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/io/File;" "getTotalSpace" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/io/File;" "getUsableSpace" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/io/File;" "isDirectory" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/io/File;" "isFile" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/io/File;" "lastModified" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/io/File;" "length" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/io/File;" "list" "()[Ljava/lang/String;" :ret :jarray :args ())
(defjava-todo "Ljava/io/File;" "listFiles" "()[Ljava/io/File;" :ret :jarray :args ())
(defjava-todo "Ljava/io/File;" "mkdir" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/io/File;" "mkdirs" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/io/File;" "renameTo" "(Ljava/io/File;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/io/File;" "toPath" "()Ljava/nio/file/Path;" :ret :jobject :args ())
(defjava-todo "Ljava/io/File;" "toURI" "()Ljava/net/URI;" :ret :jobject :args ())
(defjava-class "Ljava/io/FileDescriptor;" :foreign 1)
(defjava-todo "Ljava/io/FileDescriptor;" "sync" "()V" :ret :void :args ())
(defjava-class "Ljava/io/FileInputStream;" :foreign 1)
(defjava-todo "Ljava/io/FileInputStream;" "<init>" "(Ljava/io/File;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/io/FileInputStream;" "<init>" "(Ljava/io/FileDescriptor;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-todo "Ljava/io/FileInputStream;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/io/FileInputStream;" "close" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/FileInputStream;" "getChannel" "()Ljava/nio/channels/FileChannel;" :ret :jobject :args
  ())
(defjava-todo "Ljava/io/FileInputStream;" "readAllBytes" "()[B" :ret :jarray :args ())
(defjava-class "Ljava/io/FileNotFoundException;" :foreign 1)
(defjava-todo "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/io/FileOutputStream;" :foreign 1)
(defjava-todo "Ljava/io/FileOutputStream;" "<init>" "(Ljava/io/File;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/io/FileOutputStream;" "<init>" "(Ljava/io/File;Z)V" :ret :void :args
  ((a0 :jobject) (a1 :jboolean)))
(defjava-todo "Ljava/io/FileOutputStream;" "<init>" "(Ljava/io/FileDescriptor;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-todo "Ljava/io/FileOutputStream;" "close" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/FileOutputStream;" "getFD" "()Ljava/io/FileDescriptor;" :ret :jobject :args ())
(defjava-class "Ljava/io/FilterInputStream;" :foreign 1)
(defjava-todo "Ljava/io/FilterInputStream;" "<init>" "(Ljava/io/InputStream;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/io/FilterOutputStream;" :foreign 1)
(defjava-field "Ljava/io/FilterOutputStream;" "out" "Ljava/io/OutputStream;" :type :jobject)
(defjava-todo "Ljava/io/FilterOutputStream;" "<init>" "(Ljava/io/OutputStream;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/io/IOException;" :foreign 1)
(defjava-todo "Ljava/io/IOException;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret :void :args
  ((a0 :jstring) (a1 :jobject)))
(defjava-todo "Ljava/io/IOException;" "<init>" "(Ljava/lang/Throwable;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/io/IOException;" "getMessage" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/io/InputStream;" :foreign 1)
(defjava-todo "Ljava/io/InputStream;" "close" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/InputStream;" "read" "()I" :ret :jint :args ())
(defjava-todo "Ljava/io/InputStream;" "read" "([B)I" :ret :jint :args ((a0 :jarray)))
(defjava-todo "Ljava/io/InputStream;" "read" "([BII)I" :ret :jint :args ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/io/InputStream;" "readAllBytes" "()[B" :ret :jarray :args ())
(defjava-todo "Ljava/io/InputStream;" "readNBytes" "(I)[B" :ret :jarray :args ((a0 :jint)))
(defjava-todo "Ljava/io/InputStream;" "transferTo" "(Ljava/io/OutputStream;)J" :ret :jlong :args
  ((a0 :jobject)))
(defjava-class "Ljava/io/InterruptedIOException;" :foreign 1)
(defjava-todo "Ljava/io/InterruptedIOException;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/InterruptedIOException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/io/OutputStream;" :foreign 1)
(defjava-todo "Ljava/io/OutputStream;" "close" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/OutputStream;" "flush" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/OutputStream;" "write" "([B)V" :ret :void :args ((a0 :jarray)))
(defjava-todo "Ljava/io/OutputStream;" "write" "([BII)V" :ret :void :args
  ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-class "Ljava/io/OutputStreamWriter;" :foreign 1)
(defjava-todo "Ljava/io/OutputStreamWriter;" "<init>" "(Ljava/io/OutputStream;Ljava/nio/charset/Charset;)V"
  :ret :void
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-class "Ljava/io/PrintStream;" :foreign 1)
(defjava-todo "Ljava/io/PrintStream;" "print" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/io/PrintStream;" "println" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-class "Ljava/io/PrintWriter;" :foreign 1)
(defjava-todo "Ljava/io/PrintWriter;" "<init>" "(Ljava/io/Writer;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/io/PrintWriter;" "print" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/io/PrintWriter;" "println" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-class "Ljava/io/RandomAccessFile;" :foreign 1)
(defjava-todo "Ljava/io/RandomAccessFile;" "<init>" "(Ljava/io/File;Ljava/lang/String;)V" :ret :void :args
  ((a0 :jobject) (a1 :jstring)))
(defjava-todo "Ljava/io/RandomAccessFile;" "close" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/RandomAccessFile;" "getFD" "()Ljava/io/FileDescriptor;" :ret :jobject :args ())
(defjava-todo "Ljava/io/RandomAccessFile;" "length" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/io/RandomAccessFile;" "seek" "(J)V" :ret :void :args ((a0 :jlong)))
(defjava-todo "Ljava/io/RandomAccessFile;" "setLength" "(J)V" :ret :void :args ((a0 :jlong)))
(defjava-class "Ljava/io/Reader;" :foreign 1)
(defjava-todo "Ljava/io/Reader;" "close" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/Reader;" "read" "()I" :ret :jint :args ())
(defjava-class "Ljava/io/StringWriter;" :foreign 1)
(defjava-todo "Ljava/io/StringWriter;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/StringWriter;" "toString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/io/Writer;" :foreign 1)
(defjava-todo "Ljava/io/Writer;" "append" "(C)Ljava/io/Writer;" :ret :jobject :args ((a0 :jchar)))
(defjava-todo "Ljava/io/Writer;" "append" "(Ljava/lang/CharSequence;)Ljava/io/Writer;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/io/Writer;" "close" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/Writer;" "flush" "()V" :ret :void :args ())
(defjava-todo "Ljava/io/Writer;" "write" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/io/Writer;" "write" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-class "Ljava/lang/ArrayIndexOutOfBoundsException;" :foreign 1)
(defjava-todo "Ljava/lang/ArrayIndexOutOfBoundsException;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/ArrayIndexOutOfBoundsException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/AssertionError;" :foreign 1)
(defjava-todo "Ljava/lang/AssertionError;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/AssertionError;" "<init>" "(Ljava/lang/Object;)V" :ret :void :args ((a0 :jobject)))
(defjava-class "Ljava/lang/AutoCloseable;" :foreign 1)
(defjava-todo "Ljava/lang/AutoCloseable;" "close" "()V" :ret :void :args ())
(defjava-class "Ljava/lang/Boolean;" :foreign 1)
(defjava-field "Ljava/lang/Boolean;" "FALSE" "Ljava/lang/Boolean;" :type :jobject)
(defjava-field "Ljava/lang/Boolean;" "TRUE" "Ljava/lang/Boolean;" :type :jobject)
(defjava-todo "Ljava/lang/Boolean;" "booleanValue" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/lang/Boolean;" "getBoolean" "(Ljava/lang/String;)Z" :ret :jboolean :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/Boolean;" "parseBoolean" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/Boolean;" "valueOf" "(Ljava/lang/String;)Ljava/lang/Boolean;" :ret :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" :ret :jobject :args ((a0 :jboolean)))
(defjava-class "Ljava/lang/Byte;" :foreign 1)
(defjava-todo "Ljava/lang/Byte;" "byteValue" "()B" :ret :jbyte :args ())
(defjava-todo "Ljava/lang/Byte;" "valueOf" "(B)Ljava/lang/Byte;" :ret :jobject :args ((a0 :jbyte)))
(defjava-class "Ljava/lang/CharSequence;" :foreign 1)
(defjava-todo "Ljava/lang/CharSequence;" "charAt" "(I)C" :ret :jchar :args ((a0 :jint)))
(defjava-todo "Ljava/lang/CharSequence;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/CharSequence;" "length" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/CharSequence;" "subSequence" "(II)Ljava/lang/CharSequence;" :ret :jobject :args
  ((a0 :jint) (a1 :jint)))
(defjava-todo "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/lang/Character;" :foreign 1)
(defjava-field "Ljava/lang/Character;" "DIRECTIONALITY_LEFT_TO_RIGHT" "B" :type :jbyte)
(defjava-field "Ljava/lang/Character;" "DIRECTIONALITY_RIGHT_TO_LEFT" "B" :type :jbyte)
(defjava-field "Ljava/lang/Character;" "DIRECTIONALITY_RIGHT_TO_LEFT_ARABIC" "B" :type :jbyte)
(defjava-todo "Ljava/lang/Character;" "charCount" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Character;" "charValue" "()C" :ret :jchar :args ())
(defjava-todo "Ljava/lang/Character;" "codePointAt" "(Ljava/lang/CharSequence;I)I" :ret :jint :args
  ((a0 :jobject) (a1 :jint)))
(defjava-todo "Ljava/lang/Character;" "digit" "(CI)I" :ret :jint :args ((a0 :jchar) (a1 :jint)))
(defjava-todo "Ljava/lang/Character;" "getDirectionality" "(C)B" :ret :jbyte :args ((a0 :jchar)))
(defjava-todo "Ljava/lang/Character;" "getDirectionality" "(I)B" :ret :jbyte :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Character;" "isDigit" "(C)Z" :ret :jboolean :args ((a0 :jchar)))
(defjava-todo "Ljava/lang/Character;" "isDigit" "(I)Z" :ret :jboolean :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Character;" "isHighSurrogate" "(C)Z" :ret :jboolean :args ((a0 :jchar)))
(defjava-todo "Ljava/lang/Character;" "isISOControl" "(C)Z" :ret :jboolean :args ((a0 :jchar)))
(defjava-todo "Ljava/lang/Character;" "isLetter" "(C)Z" :ret :jboolean :args ((a0 :jchar)))
(defjava-todo "Ljava/lang/Character;" "isLetterOrDigit" "(I)Z" :ret :jboolean :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Character;" "isLowSurrogate" "(C)Z" :ret :jboolean :args ((a0 :jchar)))
(defjava-todo "Ljava/lang/Character;" "isWhitespace" "(C)Z" :ret :jboolean :args ((a0 :jchar)))
(defjava-todo "Ljava/lang/Character;" "offsetByCodePoints" "(Ljava/lang/CharSequence;II)I" :ret :jint :args
  ((a0 :jobject) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/lang/Character;" "toChars" "(I)[C" :ret :jarray :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Character;" "toCodePoint" "(CC)I" :ret :jint :args ((a0 :jchar) (a1 :jchar)))
(defjava-todo "Ljava/lang/Character;" "toUpperCase" "(C)C" :ret :jchar :args ((a0 :jchar)))
(defjava-todo "Ljava/lang/Character;" "toUpperCase" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Character;" "valueOf" "(C)Ljava/lang/Character;" :ret :jobject :args ((a0 :jchar)))
(defjava-class "Ljava/lang/Class;" :foreign 1)
(defjava-todo "Ljava/lang/Class;" "cast" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/Class;" "descriptorString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/Class;" "forName" "(Ljava/lang/String;)Ljava/lang/Class;" :ret :jclass :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/Class;" "forName" "(Ljava/lang/String;ZLjava/lang/ClassLoader;)Ljava/lang/Class;"
  :ret :jclass
  :args ((a0 :jstring) (a1 :jboolean) (a2 :jobject)))
(defjava-todo "Ljava/lang/Class;" "getClassLoader" "()Ljava/lang/ClassLoader;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/Class;" "getComponentType" "()Ljava/lang/Class;" :ret :jclass :args ())
(defjava-todo "Ljava/lang/Class;" "getConstructor" "([Ljava/lang/Class;)Ljava/lang/reflect/Constructor;" :ret
  :jobject :args
  ((a0 :jarray)))
(defjava-todo "Ljava/lang/Class;" "getDeclaredConstructor"
  "([Ljava/lang/Class;)Ljava/lang/reflect/Constructor;"
  :ret :jobject
  :args ((a0 :jarray)))
(defjava-todo "Ljava/lang/Class;" "getDeclaredField" "(Ljava/lang/String;)Ljava/lang/reflect/Field;" :ret
  :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/Class;" "getField" "(Ljava/lang/String;)Ljava/lang/reflect/Field;" :ret :jobject
  :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/Class;" "getMethod"
  "(Ljava/lang/String;[Ljava/lang/Class;)Ljava/lang/reflect/Method;"
  :ret :jobject
  :args ((a0 :jstring) (a1 :jarray)))
(defjava-todo "Ljava/lang/Class;" "getMethods" "()[Ljava/lang/reflect/Method;" :ret :jarray :args ())
(defjava-todo "Ljava/lang/Class;" "getName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/Class;" "getPackage" "()Ljava/lang/Package;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/Class;" "getSimpleName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/Class;" "isArray" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/lang/Class;" "isInstance" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-class "Ljava/lang/ClassLoader;" :foreign 1)
(defjava-todo "Ljava/lang/ClassLoader;" "<init>" "(Ljava/lang/String;Ljava/lang/ClassLoader;)V" :ret :void
  :args ((a0 :jstring) (a1 :jobject)))
(defjava-todo "Ljava/lang/ClassLoader;" "registerAsParallelCapable" "()Z" :ret :jboolean :args ())
(defjava-class "Ljava/lang/ClassNotFoundException;" :foreign 1)
(defjava-todo "Ljava/lang/ClassNotFoundException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/CloneNotSupportedException;" :foreign 1)
(defjava-todo "Ljava/lang/CloneNotSupportedException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/Comparable;" :foreign 1)
(defjava-todo "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I" :ret :jint :args ((a0 :jobject)))
(defjava-todo "Ljava/lang/Comparable;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-class "Ljava/lang/Double;" :foreign 1)
(defjava-field "Ljava/lang/Double;" "NaN" "D" :type :jdouble)
(defjava-todo "Ljava/lang/Double;" "compare" "(DD)I" :ret :jint :args ((a0 :jdouble) (a1 :jdouble)))
(defjava-todo "Ljava/lang/Double;" "doubleValue" "()D" :ret :jdouble :args ())
(defjava-todo "Ljava/lang/Double;" "floatValue" "()F" :ret :jfloat :args ())
(defjava-todo "Ljava/lang/Double;" "isInfinite" "(D)Z" :ret :jboolean :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Double;" "isNaN" "(D)Z" :ret :jboolean :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Double;" "longBitsToDouble" "(J)D" :ret :jdouble :args ((a0 :jlong)))
(defjava-todo "Ljava/lang/Double;" "longValue" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D" :ret :jdouble :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/Double;" "toString" "(D)Ljava/lang/String;" :ret :jstring :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" :ret :jobject :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Double;" "valueOf" "(Ljava/lang/String;)Ljava/lang/Double;" :ret :jobject :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/Enum;" :foreign 1)
(defjava-todo "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;" :ret
  :jobject :args
  ((a0 :jclass) (a1 :jstring)))
(defjava-class "Ljava/lang/Exception;" :foreign 1)
(defjava-todo "Ljava/lang/Exception;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret :void :args
  ((a0 :jstring) (a1 :jobject)))
(defjava-todo "Ljava/lang/Exception;" "<init>" "(Ljava/lang/Throwable;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/lang/Exception;" "getMessage" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/Exception;" "toString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/lang/ExceptionInInitializerError;" :foreign 1)
(defjava-todo "Ljava/lang/ExceptionInInitializerError;" "<init>" "(Ljava/lang/Throwable;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/lang/Float;" :foreign 1)
(defjava-field "Ljava/lang/Float;" "MAX_VALUE" "F" :type :jfloat)
(defjava-field "Ljava/lang/Float;" "NEGATIVE_INFINITY" "F" :type :jfloat)
(defjava-field "Ljava/lang/Float;" "NaN" "F" :type :jfloat)
(defjava-todo "Ljava/lang/Float;" "compare" "(FF)I" :ret :jint :args ((a0 :jfloat) (a1 :jfloat)))
(defjava-todo "Ljava/lang/Float;" "float16ToFloat" "(S)F" :ret :jfloat :args ((a0 :jshort)))
(defjava-todo "Ljava/lang/Float;" "floatToIntBits" "(F)I" :ret :jint :args ((a0 :jfloat)))
(defjava-todo "Ljava/lang/Float;" "floatToRawIntBits" "(F)I" :ret :jint :args ((a0 :jfloat)))
(defjava-todo "Ljava/lang/Float;" "floatValue" "()F" :ret :jfloat :args ())
(defjava-todo "Ljava/lang/Float;" "intBitsToFloat" "(I)F" :ret :jfloat :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Float;" "parseFloat" "(Ljava/lang/String;)F" :ret :jfloat :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;" :ret :jobject :args ((a0 :jfloat)))
(defjava-class "Ljava/lang/IllegalArgumentException;" :foreign 1)
(defjava-todo "Ljava/lang/IllegalArgumentException;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret
  :void :args
  ((a0 :jstring) (a1 :jobject)))
(defjava-todo "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/Throwable;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/lang/IllegalStateException;" :foreign 1)
(defjava-todo "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret
  :void :args
  ((a0 :jstring) (a1 :jobject)))
(defjava-todo "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/Throwable;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/lang/IndexOutOfBoundsException;" :foreign 1)
(defjava-todo "Ljava/lang/IndexOutOfBoundsException;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/IndexOutOfBoundsException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/InstantiationException;" :foreign 1)
(defjava-todo "Ljava/lang/InstantiationException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/Integer;" :foreign 1)
(defjava-field "Ljava/lang/Integer;" "MAX_VALUE" "I" :type :jint)
(defjava-field "Ljava/lang/Integer;" "MIN_VALUE" "I" :type :jint)
(defjava-todo "Ljava/lang/Integer;" "bitCount" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Integer;" "byteValue" "()B" :ret :jbyte :args ())
(defjava-todo "Ljava/lang/Integer;" "compare" "(II)I" :ret :jint :args ((a0 :jint) (a1 :jint)))
(defjava-todo "Ljava/lang/Integer;" "decode" "(Ljava/lang/String;)Ljava/lang/Integer;" :ret :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/Integer;" "getInteger" "(Ljava/lang/String;I)Ljava/lang/Integer;" :ret :jobject :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/lang/Integer;" "intValue" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/Integer;" "numberOfLeadingZeros" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I" :ret :jint :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;I)I" :ret :jint :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/lang/Integer;" "parseUnsignedInt" "(Ljava/lang/String;I)I" :ret :jint :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/lang/Integer;" "reverseBytes" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Integer;" "shortValue" "()S" :ret :jshort :args ())
(defjava-todo "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" :ret :jstring :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Integer;" "toString" "(I)Ljava/lang/String;" :ret :jstring :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" :ret :jobject :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Integer;" "valueOf" "(Ljava/lang/String;)Ljava/lang/Integer;" :ret :jobject :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/Iterable;" :foreign 1)
(defjava-todo "Ljava/lang/Iterable;" "iterator" "()Ljava/util/Iterator;" :ret :jobject :args ())
(defjava-class "Ljava/lang/Long;" :foreign 1)
(defjava-field "Ljava/lang/Long;" "MAX_VALUE" "J" :type :jlong)
(defjava-field "Ljava/lang/Long;" "MIN_VALUE" "J" :type :jlong)
(defjava-todo "Ljava/lang/Long;" "hashCode" "(J)I" :ret :jint :args ((a0 :jlong)))
(defjava-todo "Ljava/lang/Long;" "longValue" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;)J" :ret :jlong :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;I)J" :ret :jlong :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/lang/Long;" "reverseBytes" "(J)J" :ret :jlong :args ((a0 :jlong)))
(defjava-todo "Ljava/lang/Long;" "toString" "(J)Ljava/lang/String;" :ret :jstring :args ((a0 :jlong)))
(defjava-todo "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" :ret :jobject :args ((a0 :jlong)))
(defjava-todo "Ljava/lang/Long;" "valueOf" "(Ljava/lang/String;)Ljava/lang/Long;" :ret :jobject :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/Math;" :foreign 1)
(defjava-field "Ljava/lang/Math;" "PI" "D" :type :jdouble)
(defjava-todo "Ljava/lang/Math;" "abs" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "abs" "(F)F" :ret :jfloat :args ((a0 :jfloat)))
(defjava-todo "Ljava/lang/Math;" "abs" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Math;" "abs" "(J)J" :ret :jlong :args ((a0 :jlong)))
(defjava-todo "Ljava/lang/Math;" "asin" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "atan2" "(DD)D" :ret :jdouble :args ((a0 :jdouble) (a1 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "ceil" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "cos" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "exp" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "floor" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "hypot" "(DD)D" :ret :jdouble :args ((a0 :jdouble) (a1 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "max" "(DD)D" :ret :jdouble :args ((a0 :jdouble) (a1 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "max" "(FF)F" :ret :jfloat :args ((a0 :jfloat) (a1 :jfloat)))
(defjava-todo "Ljava/lang/Math;" "max" "(II)I" :ret :jint :args ((a0 :jint) (a1 :jint)))
(defjava-todo "Ljava/lang/Math;" "max" "(JJ)J" :ret :jlong :args ((a0 :jlong) (a1 :jlong)))
(defjava-todo "Ljava/lang/Math;" "min" "(DD)D" :ret :jdouble :args ((a0 :jdouble) (a1 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "min" "(FF)F" :ret :jfloat :args ((a0 :jfloat) (a1 :jfloat)))
(defjava-todo "Ljava/lang/Math;" "min" "(II)I" :ret :jint :args ((a0 :jint) (a1 :jint)))
(defjava-todo "Ljava/lang/Math;" "min" "(JJ)J" :ret :jlong :args ((a0 :jlong) (a1 :jlong)))
(defjava-todo "Ljava/lang/Math;" "pow" "(DD)D" :ret :jdouble :args ((a0 :jdouble) (a1 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "rint" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "round" "(D)J" :ret :jlong :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "round" "(F)I" :ret :jint :args ((a0 :jfloat)))
(defjava-todo "Ljava/lang/Math;" "scalb" "(FI)F" :ret :jfloat :args ((a0 :jfloat) (a1 :jint)))
(defjava-todo "Ljava/lang/Math;" "signum" "(F)F" :ret :jfloat :args ((a0 :jfloat)))
(defjava-todo "Ljava/lang/Math;" "sin" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "sqrt" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "tan" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "toDegrees" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-todo "Ljava/lang/Math;" "toRadians" "(D)D" :ret :jdouble :args ((a0 :jdouble)))
(defjava-class "Ljava/lang/NullPointerException;" :foreign 1)
(defjava-todo "Ljava/lang/NullPointerException;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/Number;" :foreign 1)
(defjava-todo "Ljava/lang/Number;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/Number;" "doubleValue" "()D" :ret :jdouble :args ())
(defjava-todo "Ljava/lang/Number;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/lang/Number;" "floatValue" "()F" :ret :jfloat :args ())
(defjava-todo "Ljava/lang/Number;" "intValue" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/Number;" "longValue" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/lang/Number;" "shortValue" "()S" :ret :jshort :args ())
(defjava-class "Ljava/lang/NumberFormatException;" :foreign 1)
(defjava-todo "Ljava/lang/NumberFormatException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/Object;" :foreign 1)
(defjava-todo "Ljava/lang/Object;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/Object;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/lang/Object;" "finalize" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;" :ret :jclass :args ())
(defjava-todo "Ljava/lang/Object;" "notifyAll" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/Object;" "toString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/Object;" "wait" "()V" :ret :void :args ())
(defjava-class "Ljava/lang/Package;" :foreign 1)
(defjava-todo "Ljava/lang/Package;" "getName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/lang/ProcessHandle;" :foreign 1)
(defjava-todo "Ljava/lang/ProcessHandle;" "current" "()Ljava/lang/ProcessHandle;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/ProcessHandle;" "pid" "()J" :ret :jlong :args ())
(defjava-class "Ljava/lang/Record;" :foreign 1)
(defjava-todo "Ljava/lang/Record;" "<init>" "()V" :ret :void :args ())
(defjava-class "Ljava/lang/Runnable;" :foreign 1)
(defjava-todo "Ljava/lang/Runnable;" "getClass" "()Ljava/lang/Class;" :ret :jclass :args ())
(defjava-todo "Ljava/lang/Runnable;" "run" "()V" :ret :void :args ())
(defjava-class "Ljava/lang/Runtime;" :foreign 1)
(defjava-todo "Ljava/lang/Runtime;" "availableProcessors" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/Runtime;" "freeMemory" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/lang/Runtime;" "getRuntime" "()Ljava/lang/Runtime;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/Runtime;" "halt" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/lang/Runtime;" "maxMemory" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/lang/Runtime;" "totalMemory" "()J" :ret :jlong :args ())
(defjava-class "Ljava/lang/RuntimeException;" :foreign 1)
(defjava-todo "Ljava/lang/RuntimeException;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret :void
  :args ((a0 :jstring) (a1 :jobject)))
(defjava-todo "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/Throwable;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/RuntimeException;" "getMessage" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/lang/SecurityException;" :foreign 1)
(defjava-todo "Ljava/lang/SecurityException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/Short;" :foreign 1)
(defjava-todo "Ljava/lang/Short;" "parseShort" "(Ljava/lang/String;)S" :ret :jshort :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/Short;" "reverseBytes" "(S)S" :ret :jshort :args ((a0 :jshort)))
(defjava-todo "Ljava/lang/Short;" "shortValue" "()S" :ret :jshort :args ())
(defjava-todo "Ljava/lang/Short;" "valueOf" "(S)Ljava/lang/Short;" :ret :jobject :args ((a0 :jshort)))
(defjava-class "Ljava/lang/StackTraceElement;" :foreign 1)
(defjava-todo "Ljava/lang/StackTraceElement;" "getClassName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/StackTraceElement;" "getFileName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/StackTraceElement;" "getLineNumber" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/StackTraceElement;" "getMethodName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/lang/StackWalker$Option;" :foreign 1)
(defjava-field "Ljava/lang/StackWalker$Option;" "RETAIN_CLASS_REFERENCE" "Ljava/lang/StackWalker$Option;" :type
  :jobject)
(defjava-class "Ljava/lang/StackWalker$StackFrame;" :foreign 1)
(defjava-todo "Ljava/lang/StackWalker$StackFrame;" "getDeclaringClass" "()Ljava/lang/Class;" :ret :jclass :args
  ())
(defjava-class "Ljava/lang/StackWalker;" :foreign 1)
(defjava-todo "Ljava/lang/StackWalker;" "getInstance" "(Ljava/lang/StackWalker$Option;)Ljava/lang/StackWalker;"
  :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/lang/StackWalker;" "walk" "(Ljava/util/function/Function;)Ljava/lang/Object;" :ret
  :jobject :args
  ((a0 :jobject)))
(defjava-class "Ljava/lang/String;" :foreign 1)
(defjava-todo "Ljava/lang/String;" "<init>" "([BIILjava/nio/charset/Charset;)V" :ret :void :args
  ((a0 :jarray) (a1 :jint) (a2 :jint) (a3 :jobject)))
(defjava-todo "Ljava/lang/String;" "<init>" "([BLjava/lang/String;)V" :ret :void :args
  ((a0 :jarray) (a1 :jstring)))
(defjava-todo "Ljava/lang/String;" "<init>" "([BLjava/nio/charset/Charset;)V" :ret :void :args
  ((a0 :jarray) (a1 :jobject)))
(defjava-todo "Ljava/lang/String;" "<init>" "([C)V" :ret :void :args ((a0 :jarray)))
(defjava-todo "Ljava/lang/String;" "<init>" "([CII)V" :ret :void :args ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/lang/String;" "charAt" "(I)C" :ret :jchar :args ((a0 :jint)))
(defjava-todo "Ljava/lang/String;" "chars" "()Ljava/util/stream/IntStream;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/String;" "codePointAt" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/lang/String;" "compareTo" "(Ljava/lang/String;)I" :ret :jint :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z" :ret :jboolean :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/lang/String;" "equalsIgnoreCase" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/String;" "format" "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;" :ret
  :jstring :args
  ((a0 :jstring) (a1 :jarray)))
(defjava-todo "Ljava/lang/String;" "format"
  "(Ljava/util/Locale;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
  :ret :jstring
  :args ((a0 :jobject) (a1 :jstring) (a2 :jarray)))
(defjava-todo "Ljava/lang/String;" "getBytes" "(Ljava/lang/String;)[B" :ret :jarray :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/String;" "getBytes" "(Ljava/nio/charset/Charset;)[B" :ret :jarray :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/String;" "getChars" "(II[CI)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint)))
(defjava-todo "Ljava/lang/String;" "hashCode" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/String;" "indexOf" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/lang/String;" "indexOf" "(II)I" :ret :jint :args ((a0 :jint) (a1 :jint)))
(defjava-todo "Ljava/lang/String;" "indexOf" "(Ljava/lang/String;)I" :ret :jint :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/String;" "indexOf" "(Ljava/lang/String;I)I" :ret :jint :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/lang/String;" "isBlank" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/lang/String;" "isEmpty" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/lang/String;" "lastIndexOf" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/lang/String;" "length" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/String;" "matches" "(Ljava/lang/String;)Z" :ret :jboolean :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/String;" "regionMatches" "(ZILjava/lang/String;II)Z" :ret :jboolean :args
  ((a0 :jboolean) (a1 :jint) (a2 :jstring) (a3 :jint) (a4 :jint)))
(defjava-todo "Ljava/lang/String;" "repeat" "(I)Ljava/lang/String;" :ret :jstring :args ((a0 :jint)))
(defjava-todo "Ljava/lang/String;" "replace" "(CC)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jchar) (a1 :jchar)))
(defjava-todo "Ljava/lang/String;" "replace"
  "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Ljava/lang/String;"
  :ret :jstring
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/lang/String;" "replaceAll" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((a0 :jstring) (a1 :jstring)))
(defjava-todo "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" :ret :jarray :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/String;" "split" "(Ljava/lang/String;I)[Ljava/lang/String;" :ret :jarray :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" :ret :jboolean :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;I)Z" :ret :jboolean :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" :ret :jstring :args ((a0 :jint)))
(defjava-todo "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jint) (a1 :jint)))
(defjava-todo "Ljava/lang/String;" "toCharArray" "()[C" :ret :jarray :args ())
(defjava-todo "Ljava/lang/String;" "toLowerCase" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/String;" "toUpperCase" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/String;" "toUpperCase" "(Ljava/util/Locale;)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/String;" "trim" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/String;" "valueOf" "(C)Ljava/lang/String;" :ret :jstring :args ((a0 :jchar)))
(defjava-todo "Ljava/lang/String;" "valueOf" "(F)Ljava/lang/String;" :ret :jstring :args ((a0 :jfloat)))
(defjava-todo "Ljava/lang/String;" "valueOf" "(I)Ljava/lang/String;" :ret :jstring :args ((a0 :jint)))
(defjava-todo "Ljava/lang/String;" "valueOf" "(J)Ljava/lang/String;" :ret :jstring :args ((a0 :jlong)))
(defjava-todo "Ljava/lang/String;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jobject)))
(defjava-class "Ljava/lang/StringBuffer;" :foreign 1)
(defjava-todo "Ljava/lang/StringBuffer;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuffer;" :ret :jobject
  :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/StringBuffer;" "insert" "(ILjava/lang/String;)Ljava/lang/StringBuffer;" :ret :jobject
  :args ((a0 :jint) (a1 :jstring)))
(defjava-class "Ljava/lang/StringBuilder;" :foreign 1)
(defjava-todo "Ljava/lang/StringBuilder;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/StringBuilder;" "<init>" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/lang/StringBuilder;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" :ret :jobject :args
  ((a0 :jchar)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(D)Ljava/lang/StringBuilder;" :ret :jobject :args
  ((a0 :jdouble)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(F)Ljava/lang/StringBuilder;" :ret :jobject :args
  ((a0 :jfloat)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;" :ret :jobject :args
  ((a0 :jint)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(J)Ljava/lang/StringBuilder;" :ret :jobject :args
  ((a0 :jlong)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;" :ret
  :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/CharSequence;II)Ljava/lang/StringBuilder;" :ret
  :jobject :args
  ((a0 :jobject) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/Object;)Ljava/lang/StringBuilder;" :ret
  :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" :ret
  :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/StringBuilder;" "append" "(Z)Ljava/lang/StringBuilder;" :ret :jobject :args
  ((a0 :jboolean)))
(defjava-todo "Ljava/lang/StringBuilder;" "charAt" "(I)C" :ret :jchar :args ((a0 :jint)))
(defjava-todo "Ljava/lang/StringBuilder;" "getChars" "(II[CI)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jarray) (a3 :jint)))
(defjava-todo "Ljava/lang/StringBuilder;" "insert" "(ILjava/lang/String;)Ljava/lang/StringBuilder;" :ret
  :jobject :args
  ((a0 :jint) (a1 :jstring)))
(defjava-todo "Ljava/lang/StringBuilder;" "length" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/StringBuilder;" "replace" "(IILjava/lang/String;)Ljava/lang/StringBuilder;" :ret
  :jobject :args
  ((a0 :jint) (a1 :jint) (a2 :jstring)))
(defjava-todo "Ljava/lang/StringBuilder;" "setLength" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/lang/System;" :foreign 1)
(defjava-field "Ljava/lang/System;" "err" "Ljava/io/PrintStream;" :type :jobject)
(defjava-todo "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V" :ret :void :args
  ((a0 :jobject) (a1 :jint) (a2 :jobject) (a3 :jint) (a4 :jint)))
(defjava-todo "Ljava/lang/System;" "currentTimeMillis" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/lang/System;" "exit" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/lang/System;" "getProperty" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/System;" "getProperty" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((a0 :jstring) (a1 :jstring)))
(defjava-todo "Ljava/lang/System;" "getenv" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jstring)))
(defjava-todo "Ljava/lang/System;" "identityHashCode" "(Ljava/lang/Object;)I" :ret :jint :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/System;" "mapLibraryName" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/System;" "nanoTime" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/lang/System;" "setProperty" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((a0 :jstring) (a1 :jstring)))
(defjava-class "Ljava/lang/Thread$UncaughtExceptionHandler;" :foreign 1)
(defjava-todo "Ljava/lang/Thread$UncaughtExceptionHandler;" "uncaughtException"
  "(Ljava/lang/Thread;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-class "Ljava/lang/Thread;" :foreign 1)
(defjava-todo "Ljava/lang/Thread;" "<init>" "(Ljava/lang/Runnable;Ljava/lang/String;)V" :ret :void :args
  ((a0 :jobject) (a1 :jstring)))
(defjava-todo "Ljava/lang/Thread;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/lang/Thread;" "currentThread" "()Ljava/lang/Thread;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/Thread;" "getDefaultUncaughtExceptionHandler"
  "()Ljava/lang/Thread$UncaughtExceptionHandler;"
  :ret :jobject
  :args ())
(defjava-todo "Ljava/lang/Thread;" "getName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/Thread;" "interrupt" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/Thread;" "setDaemon" "(Z)V" :ret :void :args ((a0 :jboolean)))
(defjava-todo "Ljava/lang/Thread;" "setDefaultUncaughtExceptionHandler"
  "(Ljava/lang/Thread$UncaughtExceptionHandler;)V"
  :ret :void
  :args ((a0 :jobject)))
(defjava-todo "Ljava/lang/Thread;" "sleep" "(J)V" :ret :void :args ((a0 :jlong)))
(defjava-todo "Ljava/lang/Thread;" "start" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/Thread;" "threadId" "()J" :ret :jlong :args ())
(defjava-class "Ljava/lang/ThreadLocal;" :foreign 1)
(defjava-todo "Ljava/lang/ThreadLocal;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/ThreadLocal;" "get" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/ThreadLocal;" "set" "(Ljava/lang/Object;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/lang/ThreadLocal;" "withInitial" "(Ljava/util/function/Supplier;)Ljava/lang/ThreadLocal;"
  :ret :jobject
  :args ((a0 :jobject)))
(defjava-class "Ljava/lang/Throwable;" :foreign 1)
(defjava-todo "Ljava/lang/Throwable;" "getCause" "()Ljava/lang/Throwable;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/Throwable;" "getClass" "()Ljava/lang/Class;" :ret :jclass :args ())
(defjava-todo "Ljava/lang/Throwable;" "getMessage" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/Throwable;" "getStackTrace" "()[Ljava/lang/StackTraceElement;" :ret :jarray :args
  ())
(defjava-todo "Ljava/lang/Throwable;" "printStackTrace" "(Ljava/io/PrintWriter;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/lang/UnsatisfiedLinkError;" :foreign 1)
(defjava-todo "Ljava/lang/UnsatisfiedLinkError;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/UnsupportedOperationException;" :foreign 1)
(defjava-todo "Ljava/lang/UnsupportedOperationException;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/lang/invoke/MethodHandle;" :foreign 1)
(defjava-todo "Ljava/lang/invoke/MethodHandle;" "invokeExact" "([Ljava/lang/Object;)Ljava/lang/Object;" :ret
  :jobject :args
  ((a0 :jarray)))
(defjava-class "Ljava/lang/invoke/MethodHandles$Lookup;" :foreign 1)
(defjava-todo "Ljava/lang/invoke/MethodHandles$Lookup;" "findStatic"
  "(Ljava/lang/Class;Ljava/lang/String;Ljava/lang/invoke/MethodType;)Ljava/lang/invoke/MethodHandle;"
  :ret :jobject
  :args ((a0 :jclass) (a1 :jstring) (a2 :jobject)))
(defjava-class "Ljava/lang/invoke/MethodHandles;" :foreign 1)
(defjava-todo "Ljava/lang/invoke/MethodHandles;" "lookup" "()Ljava/lang/invoke/MethodHandles$Lookup;" :ret
  :jobject :args
  ())
(defjava-class "Ljava/lang/invoke/MethodType;" :foreign 1)
(defjava-todo "Ljava/lang/invoke/MethodType;" "methodType"
  "(Ljava/lang/Class;Ljava/lang/Class;)Ljava/lang/invoke/MethodType;"
  :ret :jobject
  :args ((a0 :jclass) (a1 :jclass)))
(defjava-class "Ljava/lang/management/ManagementFactory;" :foreign 1)
(defjava-todo "Ljava/lang/management/ManagementFactory;" "getThreadMXBean"
  "()Ljava/lang/management/ThreadMXBean;"
  :ret :jobject
  :args ())
(defjava-class "Ljava/lang/management/ThreadMXBean;" :foreign 1)
(defjava-todo "Ljava/lang/management/ThreadMXBean;" "getCurrentThreadCpuTime" "()J" :ret :jlong :args ())
(defjava-class "Ljava/lang/ref/Cleaner;" :foreign 1)
(defjava-todo "Ljava/lang/ref/Cleaner;" "create" "()Ljava/lang/ref/Cleaner;" :ret :jobject :args ())
(defjava-todo "Ljava/lang/ref/Cleaner;" "register"
  "(Ljava/lang/Object;Ljava/lang/Runnable;)Ljava/lang/ref/Cleaner$Cleanable;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-class "Ljava/lang/ref/WeakReference;" :foreign 1)
(defjava-todo "Ljava/lang/ref/WeakReference;" "<init>" "(Ljava/lang/Object;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/ref/WeakReference;" "get" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-class "Ljava/lang/reflect/Array;" :foreign 1)
(defjava-todo "Ljava/lang/reflect/Array;" "get" "(Ljava/lang/Object;I)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject) (a1 :jint)))
(defjava-todo "Ljava/lang/reflect/Array;" "getLength" "(Ljava/lang/Object;)I" :ret :jint :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/reflect/Array;" "newInstance" "(Ljava/lang/Class;I)Ljava/lang/Object;" :ret :jobject
  :args ((a0 :jclass) (a1 :jint)))
(defjava-class "Ljava/lang/reflect/Constructor;" :foreign 1)
(defjava-todo "Ljava/lang/reflect/Constructor;" "newInstance" "([Ljava/lang/Object;)Ljava/lang/Object;" :ret
  :jobject :args
  ((a0 :jarray)))
(defjava-class "Ljava/lang/reflect/Executable;" :foreign 1)
(defjava-todo "Ljava/lang/reflect/Executable;" "getParameterTypes" "()[Ljava/lang/Class;" :ret :jarray :args
  ())
(defjava-class "Ljava/lang/reflect/Field;" :foreign 1)
(defjava-todo "Ljava/lang/reflect/Field;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/lang/reflect/Field;" "getInt" "(Ljava/lang/Object;)I" :ret :jint :args ((a0 :jobject)))
(defjava-todo "Ljava/lang/reflect/Field;" "getModifiers" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/reflect/Field;" "getType" "()Ljava/lang/Class;" :ret :jclass :args ())
(defjava-todo "Ljava/lang/reflect/Field;" "setAccessible" "(Z)V" :ret :void :args ((a0 :jboolean)))
(defjava-class "Ljava/lang/reflect/InvocationTargetException;" :foreign 1)
(defjava-todo "Ljava/lang/reflect/InvocationTargetException;" "getCause" "()Ljava/lang/Throwable;" :ret
  :jobject :args
  ())
(defjava-class "Ljava/lang/reflect/Method;" :foreign 1)
(defjava-todo "Ljava/lang/reflect/Method;" "getName" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/lang/reflect/Method;" "getParameterCount" "()I" :ret :jint :args ())
(defjava-todo "Ljava/lang/reflect/Method;" "getParameterTypes" "()[Ljava/lang/Class;" :ret :jarray :args ())
(defjava-todo "Ljava/lang/reflect/Method;" "getReturnType" "()Ljava/lang/Class;" :ret :jclass :args ())
(defjava-todo "Ljava/lang/reflect/Method;" "invoke" "(Ljava/lang/Object;[Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jarray)))
(defjava-class "Ljava/lang/reflect/Modifier;" :foreign 1)
(defjava-todo "Ljava/lang/reflect/Modifier;" "isStatic" "(I)Z" :ret :jboolean :args ((a0 :jint)))
(defjava-class "Ljava/math/BigInteger;" :foreign 1)
(defjava-field "Ljava/math/BigInteger;" "ONE" "Ljava/math/BigInteger;" :type :jobject)
(defjava-class "Ljava/math/RoundingMode;" :foreign 1)
(defjava-todo "Ljava/math/RoundingMode;" "valueOf" "(I)Ljava/math/RoundingMode;" :ret :jobject :args
  ((a0 :jint)))
(defjava-class "Ljava/net/HttpURLConnection;" :foreign 1)
(defjava-todo "Ljava/net/HttpURLConnection;" "addRequestProperty" "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((a0 :jstring) (a1 :jstring)))
(defjava-todo "Ljava/net/HttpURLConnection;" "getContentEncoding" "()Ljava/lang/String;" :ret :jstring :args
  ())
(defjava-todo "Ljava/net/HttpURLConnection;" "getContentLengthLong" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/net/HttpURLConnection;" "getContentType" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/net/HttpURLConnection;" "getErrorStream" "()Ljava/io/InputStream;" :ret :jobject :args
  ())
(defjava-todo "Ljava/net/HttpURLConnection;" "getHeaderFields" "()Ljava/util/Map;" :ret :jobject :args ())
(defjava-todo "Ljava/net/HttpURLConnection;" "getInputStream" "()Ljava/io/InputStream;" :ret :jobject :args
  ())
(defjava-todo "Ljava/net/HttpURLConnection;" "getOutputStream" "()Ljava/io/OutputStream;" :ret :jobject :args
  ())
(defjava-todo "Ljava/net/HttpURLConnection;" "getResponseCode" "()I" :ret :jint :args ())
(defjava-todo "Ljava/net/HttpURLConnection;" "getResponseMessage" "()Ljava/lang/String;" :ret :jstring :args
  ())
(defjava-todo "Ljava/net/HttpURLConnection;" "setChunkedStreamingMode" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/net/HttpURLConnection;" "setConnectTimeout" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/net/HttpURLConnection;" "setDoOutput" "(Z)V" :ret :void :args ((a0 :jboolean)))
(defjava-todo "Ljava/net/HttpURLConnection;" "setFixedLengthStreamingMode" "(J)V" :ret :void :args
  ((a0 :jlong)))
(defjava-todo "Ljava/net/HttpURLConnection;" "setInstanceFollowRedirects" "(Z)V" :ret :void :args
  ((a0 :jboolean)))
(defjava-todo "Ljava/net/HttpURLConnection;" "setReadTimeout" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/net/HttpURLConnection;" "setRequestMethod" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-todo "Ljava/net/HttpURLConnection;" "setRequestProperty" "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((a0 :jstring) (a1 :jstring)))
(defjava-todo "Ljava/net/HttpURLConnection;" "setUseCaches" "(Z)V" :ret :void :args ((a0 :jboolean)))
(defjava-class "Ljava/net/InetAddress;" :foreign 1)
(defjava-todo "Ljava/net/InetAddress;" "getAllByName" "(Ljava/lang/String;)[Ljava/net/InetAddress;" :ret
  :jarray :args
  ((a0 :jstring)))
(defjava-todo "Ljava/net/InetAddress;" "getByAddress" "(Ljava/lang/String;[B)Ljava/net/InetAddress;" :ret
  :jobject :args
  ((a0 :jstring) (a1 :jarray)))
(defjava-todo "Ljava/net/InetAddress;" "getByName" "(Ljava/lang/String;)Ljava/net/InetAddress;" :ret :jobject
  :args ((a0 :jstring)))
(defjava-todo "Ljava/net/InetAddress;" "getHostAddress" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/net/InetAddress;" "getLoopbackAddress" "()Ljava/net/InetAddress;" :ret :jobject :args ())
(defjava-class "Ljava/net/InetSocketAddress;" :foreign 1)
(defjava-todo "Ljava/net/InetSocketAddress;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/net/InetSocketAddress;" "<init>" "(Ljava/net/InetAddress;I)V" :ret :void :args
  ((a0 :jobject) (a1 :jint)))
(defjava-class "Ljava/net/Proxy$Type;" :foreign 1)
(defjava-field "Ljava/net/Proxy$Type;" "SOCKS" "Ljava/net/Proxy$Type;" :type :jobject)
(defjava-class "Ljava/net/Proxy;" :foreign 1)
(defjava-field "Ljava/net/Proxy;" "NO_PROXY" "Ljava/net/Proxy;" :type :jobject)
(defjava-todo "Ljava/net/Proxy;" "<init>" "(Ljava/net/Proxy$Type;Ljava/net/SocketAddress;)V" :ret :void :args
  ((a0 :jobject) (a1 :jobject)))
(defjava-class "Ljava/net/ProxySelector;" :foreign 1)
(defjava-todo "Ljava/net/ProxySelector;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/net/ProxySelector;" "setDefault" "(Ljava/net/ProxySelector;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/net/ResponseCache;" :foreign 1)
(defjava-todo "Ljava/net/ResponseCache;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/net/ResponseCache;" "getDefault" "()Ljava/net/ResponseCache;" :ret :jobject :args ())
(defjava-todo "Ljava/net/ResponseCache;" "setDefault" "(Ljava/net/ResponseCache;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/net/Socket;" :foreign 1)
(defjava-todo "Ljava/net/Socket;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/net/Socket;" "bind" "(Ljava/net/SocketAddress;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/net/Socket;" "connect" "(Ljava/net/SocketAddress;I)V" :ret :void :args
  ((a0 :jobject) (a1 :jint)))
(defjava-todo "Ljava/net/Socket;" "isClosed" "()Z" :ret :jboolean :args ())
(defjava-class "Ljava/net/URI;" :foreign 1)
(defjava-todo "Ljava/net/URI;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;" :ret :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/net/URI;" "getHost" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/net/URI;" "getPath" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/net/URI;" "getPort" "()I" :ret :jint :args ())
(defjava-todo "Ljava/net/URI;" "getRawQuery" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/net/URI;" "getScheme" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/net/URI;" "isAbsolute" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/net/URI;" "resolve" "(Ljava/net/URI;)Ljava/net/URI;" :ret :jobject :args ((a0 :jobject)))
(defjava-todo "Ljava/net/URI;" "toASCIIString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/net/URI;" "toURL" "()Ljava/net/URL;" :ret :jobject :args ())
(defjava-class "Ljava/net/URL;" :foreign 1)
(defjava-todo "Ljava/net/URL;" "openConnection" "()Ljava/net/URLConnection;" :ret :jobject :args ())
(defjava-class "Ljava/net/URLDecoder;" :foreign 1)
(defjava-todo "Ljava/net/URLDecoder;" "decode" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((a0 :jstring) (a1 :jstring)))
(defjava-class "Ljava/net/URLEncoder;" :foreign 1)
(defjava-todo "Ljava/net/URLEncoder;" "encode" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((a0 :jstring) (a1 :jstring)))
(defjava-class "Ljava/net/UnknownHostException;" :foreign 1)
(defjava-todo "Ljava/net/UnknownHostException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/net/spi/InetAddressResolver$LookupPolicy;" :foreign 1)
(defjava-field "Ljava/net/spi/InetAddressResolver$LookupPolicy;" "IPV4" "I" :type :jint)
(defjava-field "Ljava/net/spi/InetAddressResolver$LookupPolicy;" "IPV6" "I" :type :jint)
(defjava-todo "Ljava/net/spi/InetAddressResolver$LookupPolicy;" "characteristics" "()I" :ret :jint :args ())
(defjava-class "Ljava/net/spi/InetAddressResolver;" :foreign 1)
(defjava-todo "Ljava/net/spi/InetAddressResolver;" "lookupByAddress" "([B)Ljava/lang/String;" :ret :jstring
  :args ((a0 :jarray)))
(defjava-todo "Ljava/net/spi/InetAddressResolver;" "lookupByName"
  "(Ljava/lang/String;Ljava/net/spi/InetAddressResolver$LookupPolicy;)Ljava/util/stream/Stream;"
  :ret :jobject
  :args ((a0 :jstring) (a1 :jobject)))
(defjava-class "Ljava/net/spi/InetAddressResolverProvider$Configuration;" :foreign 1)
(defjava-todo "Ljava/net/spi/InetAddressResolverProvider$Configuration;" "builtinResolver"
  "()Ljava/net/spi/InetAddressResolver;"
  :ret :jobject
  :args ())
(defjava-class "Ljava/net/spi/InetAddressResolverProvider;" :foreign 1)
(defjava-todo "Ljava/net/spi/InetAddressResolverProvider;" "<init>" "()V" :ret :void :args ())
(defjava-class "Ljava/nio/Buffer;" :foreign 1)
(defjava-todo "Ljava/nio/Buffer;" "array" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-todo "Ljava/nio/Buffer;" "arrayOffset" "()I" :ret :jint :args ())
(defjava-todo "Ljava/nio/Buffer;" "hasArray" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/nio/Buffer;" "isDirect" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/nio/Buffer;" "position" "()I" :ret :jint :args ())
(defjava-class "Ljava/nio/ByteBuffer;" :foreign 1)
(defjava-todo "Ljava/nio/ByteBuffer;" "allocate" "(I)Ljava/nio/ByteBuffer;" :ret :jobject :args ((a0 :jint)))
(defjava-todo "Ljava/nio/ByteBuffer;" "allocateDirect" "(I)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jint)))
(defjava-todo "Ljava/nio/ByteBuffer;" "array" "()[B" :ret :jarray :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "capacity" "()I" :ret :jint :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "duplicate" "()Ljava/nio/ByteBuffer;" :ret :jobject :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "get" "()B" :ret :jbyte :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "get" "(I)B" :ret :jbyte :args ((a0 :jint)))
(defjava-todo "Ljava/nio/ByteBuffer;" "get" "(I[B)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jint) (a1 :jarray)))
(defjava-todo "Ljava/nio/ByteBuffer;" "get" "([B)Ljava/nio/ByteBuffer;" :ret :jobject :args ((a0 :jarray)))
(defjava-todo "Ljava/nio/ByteBuffer;" "getChar" "()C" :ret :jchar :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "getDouble" "()D" :ret :jdouble :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "getFloat" "()F" :ret :jfloat :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "getInt" "()I" :ret :jint :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "getInt" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/nio/ByteBuffer;" "getLong" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "getShort" "()S" :ret :jshort :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "getShort" "(I)S" :ret :jshort :args ((a0 :jint)))
(defjava-todo "Ljava/nio/ByteBuffer;" "hasRemaining" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "limit" "()I" :ret :jint :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "order" "(Ljava/nio/ByteOrder;)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/nio/ByteBuffer;" "position" "()I" :ret :jint :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "position" "(I)Ljava/nio/ByteBuffer;" :ret :jobject :args ((a0 :jint)))
(defjava-todo "Ljava/nio/ByteBuffer;" "put" "(B)Ljava/nio/ByteBuffer;" :ret :jobject :args ((a0 :jbyte)))
(defjava-todo "Ljava/nio/ByteBuffer;" "put" "(I[B)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jint) (a1 :jarray)))
(defjava-todo "Ljava/nio/ByteBuffer;" "put" "([BII)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/nio/ByteBuffer;" "putChar" "(C)Ljava/nio/ByteBuffer;" :ret :jobject :args ((a0 :jchar)))
(defjava-todo "Ljava/nio/ByteBuffer;" "putDouble" "(D)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jdouble)))
(defjava-todo "Ljava/nio/ByteBuffer;" "putFloat" "(F)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jfloat)))
(defjava-todo "Ljava/nio/ByteBuffer;" "putInt" "(I)Ljava/nio/ByteBuffer;" :ret :jobject :args ((a0 :jint)))
(defjava-todo "Ljava/nio/ByteBuffer;" "putInt" "(II)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jint) (a1 :jint)))
(defjava-todo "Ljava/nio/ByteBuffer;" "putLong" "(J)Ljava/nio/ByteBuffer;" :ret :jobject :args ((a0 :jlong)))
(defjava-todo "Ljava/nio/ByteBuffer;" "putShort" "(IS)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jint) (a1 :jshort)))
(defjava-todo "Ljava/nio/ByteBuffer;" "putShort" "(S)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jshort)))
(defjava-todo "Ljava/nio/ByteBuffer;" "remaining" "()I" :ret :jint :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "slice" "()Ljava/nio/ByteBuffer;" :ret :jobject :args ())
(defjava-todo "Ljava/nio/ByteBuffer;" "wrap" "([B)Ljava/nio/ByteBuffer;" :ret :jobject :args ((a0 :jarray)))
(defjava-todo "Ljava/nio/ByteBuffer;" "wrap" "([BII)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-class "Ljava/nio/ByteOrder;" :foreign 1)
(defjava-field "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;" :type :jobject)
(defjava-field "Ljava/nio/ByteOrder;" "LITTLE_ENDIAN" "Ljava/nio/ByteOrder;" :type :jobject)
(defjava-todo "Ljava/nio/ByteOrder;" "nativeOrder" "()Ljava/nio/ByteOrder;" :ret :jobject :args ())
(defjava-class "Ljava/nio/IntBuffer;" :foreign 1)
(defjava-todo "Ljava/nio/IntBuffer;" "get" "([III)Ljava/nio/IntBuffer;" :ret :jobject :args
  ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/nio/IntBuffer;" "put" "(I)Ljava/nio/IntBuffer;" :ret :jobject :args ((a0 :jint)))
(defjava-todo "Ljava/nio/IntBuffer;" "remaining" "()I" :ret :jint :args ())
(defjava-class "Ljava/nio/channels/FileChannel;" :foreign 1)
(defjava-todo "Ljava/nio/channels/FileChannel;" "position" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/nio/channels/FileChannel;" "position" "(J)Ljava/nio/channels/FileChannel;" :ret :jobject
  :args ((a0 :jlong)))
(defjava-todo "Ljava/nio/channels/FileChannel;" "read" "(Ljava/nio/ByteBuffer;J)I" :ret :jint :args
  ((a0 :jobject) (a1 :jlong)))
(defjava-todo "Ljava/nio/channels/FileChannel;" "size" "()J" :ret :jlong :args ())
(defjava-class "Ljava/nio/charset/Charset;" :foreign 1)
(defjava-todo "Ljava/nio/charset/Charset;" "forName" "(Ljava/lang/String;)Ljava/nio/charset/Charset;" :ret
  :jobject :args
  ((a0 :jstring)))
(defjava-class "Ljava/nio/charset/StandardCharsets;" :foreign 1)
(defjava-field "Ljava/nio/charset/StandardCharsets;" "ISO_8859_1" "Ljava/nio/charset/Charset;" :type :jobject)
(defjava-field "Ljava/nio/charset/StandardCharsets;" "US_ASCII" "Ljava/nio/charset/Charset;" :type :jobject)
(defjava-field "Ljava/nio/charset/StandardCharsets;" "UTF_16BE" "Ljava/nio/charset/Charset;" :type :jobject)
(defjava-field "Ljava/nio/charset/StandardCharsets;" "UTF_8" "Ljava/nio/charset/Charset;" :type :jobject)
(defjava-class "Ljava/nio/file/FileSystem;" :foreign 1)
(defjava-todo "Ljava/nio/file/FileSystem;" "newWatchService" "()Ljava/nio/file/WatchService;" :ret :jobject
  :args ())
(defjava-class "Ljava/nio/file/FileSystems;" :foreign 1)
(defjava-todo "Ljava/nio/file/FileSystems;" "getDefault" "()Ljava/nio/file/FileSystem;" :ret :jobject :args
  ())
(defjava-class "Ljava/nio/file/Files;" :foreign 1)
(defjava-todo "Ljava/nio/file/Files;" "copy"
  "(Ljava/nio/file/Path;Ljava/nio/file/Path;[Ljava/nio/file/CopyOption;)Ljava/nio/file/Path;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject) (a2 :jarray)))
(defjava-todo "Ljava/nio/file/Files;" "createSymbolicLink"
  "(Ljava/nio/file/Path;Ljava/nio/file/Path;[Ljava/nio/file/attribute/FileAttribute;)Ljava/nio/file/Path;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject) (a2 :jarray)))
(defjava-todo "Ljava/nio/file/Files;" "exists" "(Ljava/nio/file/Path;[Ljava/nio/file/LinkOption;)Z" :ret
  :jboolean :args
  ((a0 :jobject) (a1 :jarray)))
(defjava-todo "Ljava/nio/file/Files;" "getLastModifiedTime"
  "(Ljava/nio/file/Path;[Ljava/nio/file/LinkOption;)Ljava/nio/file/attribute/FileTime;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jarray)))
(defjava-todo "Ljava/nio/file/Files;" "isDirectory" "(Ljava/nio/file/Path;[Ljava/nio/file/LinkOption;)Z" :ret
  :jboolean :args
  ((a0 :jobject) (a1 :jarray)))
(defjava-todo "Ljava/nio/file/Files;" "isSymbolicLink" "(Ljava/nio/file/Path;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/nio/file/Files;" "readAllBytes" "(Ljava/nio/file/Path;)[B" :ret :jarray :args
  ((a0 :jobject)))
(defjava-todo "Ljava/nio/file/Files;" "readAllLines" "(Ljava/nio/file/Path;)Ljava/util/List;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/nio/file/Files;" "readSymbolicLink" "(Ljava/nio/file/Path;)Ljava/nio/file/Path;" :ret
  :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/nio/file/Files;" "size" "(Ljava/nio/file/Path;)J" :ret :jlong :args ((a0 :jobject)))
(defjava-todo "Ljava/nio/file/Files;" "write"
  "(Ljava/nio/file/Path;[B[Ljava/nio/file/OpenOption;)Ljava/nio/file/Path;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jarray) (a2 :jarray)))
(defjava-class "Ljava/nio/file/LinkOption;" :foreign 1)
(defjava-field "Ljava/nio/file/LinkOption;" "NOFOLLOW_LINKS" "Ljava/nio/file/LinkOption;" :type :jobject)
(defjava-class "Ljava/nio/file/Path;" :foreign 1)
(defjava-todo "Ljava/nio/file/Path;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/nio/file/Path;" "of" "(Ljava/lang/String;[Ljava/lang/String;)Ljava/nio/file/Path;" :ret
  :jobject :args
  ((a0 :jstring) (a1 :jarray)))
(defjava-todo "Ljava/nio/file/Path;" "register"
  "(Ljava/nio/file/WatchService;[Ljava/nio/file/WatchEvent$Kind;)Ljava/nio/file/WatchKey;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jarray)))
(defjava-todo "Ljava/nio/file/Path;" "toString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/nio/file/Paths;" :foreign 1)
(defjava-todo "Ljava/nio/file/Paths;" "get" "(Ljava/lang/String;[Ljava/lang/String;)Ljava/nio/file/Path;" :ret
  :jobject :args
  ((a0 :jstring) (a1 :jarray)))
(defjava-class "Ljava/nio/file/StandardWatchEventKinds;" :foreign 1)
(defjava-field "Ljava/nio/file/StandardWatchEventKinds;" "ENTRY_CREATE" "Ljava/nio/file/WatchEvent$Kind;" :type
  :jobject)
(defjava-field "Ljava/nio/file/StandardWatchEventKinds;" "ENTRY_DELETE" "Ljava/nio/file/WatchEvent$Kind;" :type
  :jobject)
(defjava-field "Ljava/nio/file/StandardWatchEventKinds;" "ENTRY_MODIFY" "Ljava/nio/file/WatchEvent$Kind;" :type
  :jobject)
(defjava-class "Ljava/nio/file/WatchEvent;" :foreign 1)
(defjava-todo "Ljava/nio/file/WatchEvent;" "context" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-todo "Ljava/nio/file/WatchEvent;" "kind" "()Ljava/nio/file/WatchEvent$Kind;" :ret :jobject :args ())
(defjava-class "Ljava/nio/file/WatchKey;" :foreign 1)
(defjava-todo "Ljava/nio/file/WatchKey;" "pollEvents" "()Ljava/util/List;" :ret :jobject :args ())
(defjava-todo "Ljava/nio/file/WatchKey;" "reset" "()Z" :ret :jboolean :args ())
(defjava-class "Ljava/nio/file/WatchService;" :foreign 1)
(defjava-todo "Ljava/nio/file/WatchService;" "close" "()V" :ret :void :args ())
(defjava-todo "Ljava/nio/file/WatchService;" "take" "()Ljava/nio/file/WatchKey;" :ret :jobject :args ())
(defjava-class "Ljava/nio/file/attribute/FileTime;" :foreign 1)
(defjava-todo "Ljava/nio/file/attribute/FileTime;" "toMillis" "()J" :ret :jlong :args ())
(defjava-class "Ljava/security/InvalidParameterException;" :foreign 1)
(defjava-todo "Ljava/security/InvalidParameterException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/security/MessageDigest;" :foreign 1)
(defjava-todo "Ljava/security/MessageDigest;" "digest" "([B)[B" :ret :jarray :args ((a0 :jarray)))
(defjava-todo "Ljava/security/MessageDigest;" "getInstance" "(Ljava/lang/String;)Ljava/security/MessageDigest;"
  :ret :jobject
  :args ((a0 :jstring)))
(defjava-class "Ljava/security/cert/X509Certificate;" :foreign 1)
(defjava-todo "Ljava/security/cert/X509Certificate;" "getIssuerX500Principal"
  "()Ljavax/security/auth/x500/X500Principal;"
  :ret :jobject
  :args ())
(defjava-todo "Ljava/security/cert/X509Certificate;" "getNotAfter" "()Ljava/util/Date;" :ret :jobject :args
  ())
(defjava-todo "Ljava/security/cert/X509Certificate;" "getNotBefore" "()Ljava/util/Date;" :ret :jobject :args
  ())
(defjava-todo "Ljava/security/cert/X509Certificate;" "getSubjectAlternativeNames" "()Ljava/util/Collection;"
  :ret :jobject
  :args ())
(defjava-todo "Ljava/security/cert/X509Certificate;" "getSubjectX500Principal"
  "()Ljavax/security/auth/x500/X500Principal;"
  :ret :jobject
  :args ())
(defjava-class "Ljava/text/BreakIterator;" :foreign 1)
(defjava-field "Ljava/text/BreakIterator;" "DONE" "I" :type :jint)
(defjava-todo "Ljava/text/BreakIterator;" "current" "()I" :ret :jint :args ())
(defjava-todo "Ljava/text/BreakIterator;" "first" "()I" :ret :jint :args ())
(defjava-todo "Ljava/text/BreakIterator;" "following" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/text/BreakIterator;" "getCharacterInstance" "()Ljava/text/BreakIterator;" :ret :jobject
  :args ())
(defjava-todo "Ljava/text/BreakIterator;" "getLineInstance" "(Ljava/util/Locale;)Ljava/text/BreakIterator;"
  :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/text/BreakIterator;" "next" "()I" :ret :jint :args ())
(defjava-todo "Ljava/text/BreakIterator;" "preceding" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/text/BreakIterator;" "setText" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-class "Ljava/text/DateFormat;" :foreign 1)
(defjava-field "Ljava/text/DateFormat;" "MEDIUM" "I" :type :jint)
(defjava-field "Ljava/text/DateFormat;" "SHORT" "I" :type :jint)
(defjava-todo "Ljava/text/DateFormat;" "format" "(Ljava/util/Date;)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jobject)))
(defjava-todo "Ljava/text/DateFormat;" "getDateInstance" "(I)Ljava/text/DateFormat;" :ret :jobject :args
  ((a0 :jint)))
(defjava-todo "Ljava/text/DateFormat;" "getTimeInstance" "(I)Ljava/text/DateFormat;" :ret :jobject :args
  ((a0 :jint)))
(defjava-class "Ljava/text/DecimalFormat;" :foreign 1)
(defjava-todo "Ljava/text/DecimalFormat;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/text/DecimalFormat;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/text/DecimalFormat;" "<init>" "(Ljava/lang/String;Ljava/text/DecimalFormatSymbols;)V" :ret
  :void :args
  ((a0 :jstring) (a1 :jobject)))
(defjava-todo "Ljava/text/DecimalFormat;" "applyPattern" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-todo "Ljava/text/DecimalFormat;" "getGroupingSize" "()I" :ret :jint :args ())
(defjava-todo "Ljava/text/DecimalFormat;" "setDecimalFormatSymbols" "(Ljava/text/DecimalFormatSymbols;)V" :ret
  :void :args
  ((a0 :jobject)))
(defjava-todo "Ljava/text/DecimalFormat;" "setGroupingSize" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/text/DecimalFormat;" "setRoundingMode" "(Ljava/math/RoundingMode;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-todo "Ljava/text/DecimalFormat;" "toPattern" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/text/DecimalFormatSymbols;" :foreign 1)
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "<init>" "(Ljava/util/Locale;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "getDecimalSeparator" "()C" :ret :jchar :args ())
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "getExponentSeparator" "()Ljava/lang/String;" :ret :jstring
  :args ())
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "getGroupingSeparator" "()C" :ret :jchar :args ())
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "getMinusSign" "()C" :ret :jchar :args ())
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "getZeroDigit" "()C" :ret :jchar :args ())
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "setDecimalSeparator" "(C)V" :ret :void :args ((a0 :jchar)))
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "setGroupingSeparator" "(C)V" :ret :void :args ((a0 :jchar)))
(defjava-todo "Ljava/text/DecimalFormatSymbols;" "setZeroDigit" "(C)V" :ret :void :args ((a0 :jchar)))
(defjava-class "Ljava/text/NumberFormat;" :foreign 1)
(defjava-todo "Ljava/text/NumberFormat;" "format" "(D)Ljava/lang/String;" :ret :jstring :args ((a0 :jdouble)))
(defjava-todo "Ljava/text/NumberFormat;" "format" "(J)Ljava/lang/String;" :ret :jstring :args ((a0 :jlong)))
(defjava-todo "Ljava/text/NumberFormat;" "format" "(Ljava/lang/Object;)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jobject)))
(defjava-todo "Ljava/text/NumberFormat;" "getInstance" "(Ljava/util/Locale;)Ljava/text/NumberFormat;" :ret
  :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/text/NumberFormat;" "parse" "(Ljava/lang/String;)Ljava/lang/Number;" :ret :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/text/NumberFormat;" "setGroupingUsed" "(Z)V" :ret :void :args ((a0 :jboolean)))
(defjava-todo "Ljava/text/NumberFormat;" "setMaximumFractionDigits" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/text/NumberFormat;" "setMinimumFractionDigits" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-class "Ljava/text/SimpleDateFormat;" :foreign 1)
(defjava-todo "Ljava/text/SimpleDateFormat;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-todo "Ljava/text/SimpleDateFormat;" "<init>" "(Ljava/lang/String;Ljava/util/Locale;)V" :ret :void
  :args ((a0 :jstring) (a1 :jobject)))
(defjava-todo "Ljava/text/SimpleDateFormat;" "format" "(Ljava/util/Date;)Ljava/lang/String;" :ret :jstring
  :args ((a0 :jobject)))
(defjava-todo "Ljava/text/SimpleDateFormat;" "parse" "(Ljava/lang/String;)Ljava/util/Date;" :ret :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/text/SimpleDateFormat;" "setTimeZone" "(Ljava/util/TimeZone;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/time/Clock;" :foreign 1)
(defjava-todo "Ljava/time/Clock;" "systemUTC" "()Ljava/time/Clock;" :ret :jobject :args ())
(defjava-class "Ljava/time/Duration;" :foreign 1)
(defjava-field "Ljava/time/Duration;" "ZERO" "Ljava/time/Duration;" :type :jobject)
(defjava-class "Ljava/time/Instant;" :foreign 1)
(defjava-field "Ljava/time/Instant;" "MAX" "Ljava/time/Instant;" :type :jobject)
(defjava-field "Ljava/time/Instant;" "MIN" "Ljava/time/Instant;" :type :jobject)
(defjava-todo "Ljava/time/Instant;" "atZone" "(Ljava/time/ZoneId;)Ljava/time/ZonedDateTime;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/time/Instant;" "ofEpochMilli" "(J)Ljava/time/Instant;" :ret :jobject :args ((a0 :jlong)))
(defjava-class "Ljava/time/LocalDate;" :foreign 1)
(defjava-todo "Ljava/time/LocalDate;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/time/LocalDate;" "now" "(Ljava/time/ZoneId;)Ljava/time/LocalDate;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-class "Ljava/time/ZoneId;" :foreign 1)
(defjava-todo "Ljava/time/ZoneId;" "systemDefault" "()Ljava/time/ZoneId;" :ret :jobject :args ())
(defjava-class "Ljava/time/ZonedDateTime;" :foreign 1)
(defjava-todo "Ljava/time/ZonedDateTime;" "toLocalDate" "()Ljava/time/LocalDate;" :ret :jobject :args ())
(defjava-class "Ljava/util/ArrayDeque;" :foreign 1)
(defjava-todo "Ljava/util/ArrayDeque;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/ArrayDeque;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/ArrayDeque;" "poll" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-class "Ljava/util/ArrayList;" :foreign 1)
(defjava-todo "Ljava/util/ArrayList;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/ArrayList;" "<init>" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "add" "(ILjava/lang/Object;)V" :ret :void :args
  ((a0 :jint) (a1 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "addAll" "(Ljava/util/Collection;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "clear" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/ArrayList;" "contains" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;" :ret :jobject :args ((a0 :jint)))
(defjava-todo "Ljava/util/ArrayList;" "indexOf" "(Ljava/lang/Object;)I" :ret :jint :args ((a0 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "isEmpty" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;" :ret :jobject :args ())
(defjava-todo "Ljava/util/ArrayList;" "remove" "(I)Ljava/lang/Object;" :ret :jobject :args ((a0 :jint)))
(defjava-todo "Ljava/util/ArrayList;" "remove" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "removeIf" "(Ljava/util/function/Predicate;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "set" "(ILjava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jint) (a1 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "size" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/ArrayList;" "sort" "(Ljava/util/Comparator;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/ArrayList;" "stream" "()Ljava/util/stream/Stream;" :ret :jobject :args ())
(defjava-todo "Ljava/util/ArrayList;" "toArray" "()[Ljava/lang/Object;" :ret :jarray :args ())
(defjava-todo "Ljava/util/ArrayList;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;" :ret :jarray :args
  ((a0 :jarray)))
(defjava-class "Ljava/util/Arrays;" :foreign 1)
(defjava-todo "Ljava/util/Arrays;" "asList" "([Ljava/lang/Object;)Ljava/util/List;" :ret :jobject :args
  ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "binarySearch" "([II)I" :ret :jint :args ((a0 :jarray) (a1 :jint)))
(defjava-todo "Ljava/util/Arrays;" "binarySearch" "([IIII)I" :ret :jint :args
  ((a0 :jarray) (a1 :jint) (a2 :jint) (a3 :jint)))
(defjava-todo "Ljava/util/Arrays;" "binarySearch" "([JIIJ)I" :ret :jint :args
  ((a0 :jarray) (a1 :jint) (a2 :jint) (a3 :jlong)))
(defjava-todo "Ljava/util/Arrays;" "copyOf" "([BI)[B" :ret :jarray :args ((a0 :jarray) (a1 :jint)))
(defjava-todo "Ljava/util/Arrays;" "copyOf" "([FI)[F" :ret :jarray :args ((a0 :jarray) (a1 :jint)))
(defjava-todo "Ljava/util/Arrays;" "copyOf" "([II)[I" :ret :jarray :args ((a0 :jarray) (a1 :jint)))
(defjava-todo "Ljava/util/Arrays;" "copyOf" "([JI)[J" :ret :jarray :args ((a0 :jarray) (a1 :jint)))
(defjava-todo "Ljava/util/Arrays;" "copyOf" "([Ljava/lang/Object;I)[Ljava/lang/Object;" :ret :jarray :args
  ((a0 :jarray) (a1 :jint)))
(defjava-todo "Ljava/util/Arrays;" "copyOf" "([ZI)[Z" :ret :jarray :args ((a0 :jarray) (a1 :jint)))
(defjava-todo "Ljava/util/Arrays;" "copyOfRange" "([BII)[B" :ret :jarray :args
  ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/util/Arrays;" "copyOfRange" "([FII)[F" :ret :jarray :args
  ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/util/Arrays;" "copyOfRange" "([III)[I" :ret :jarray :args
  ((a0 :jarray) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/util/Arrays;" "equals" "([B[B)Z" :ret :jboolean :args ((a0 :jarray) (a1 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "equals" "([F[F)Z" :ret :jboolean :args ((a0 :jarray) (a1 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "equals" "([I[I)Z" :ret :jboolean :args ((a0 :jarray) (a1 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "equals" "([Ljava/lang/Object;[Ljava/lang/Object;)Z" :ret :jboolean :args
  ((a0 :jarray) (a1 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "fill" "([CC)V" :ret :void :args ((a0 :jarray) (a1 :jchar)))
(defjava-todo "Ljava/util/Arrays;" "fill" "([CIIC)V" :ret :void :args
  ((a0 :jarray) (a1 :jint) (a2 :jint) (a3 :jchar)))
(defjava-todo "Ljava/util/Arrays;" "fill" "([FF)V" :ret :void :args ((a0 :jarray) (a1 :jfloat)))
(defjava-todo "Ljava/util/Arrays;" "fill" "([II)V" :ret :void :args ((a0 :jarray) (a1 :jint)))
(defjava-todo "Ljava/util/Arrays;" "fill" "([Ljava/lang/Object;IILjava/lang/Object;)V" :ret :void :args
  ((a0 :jarray) (a1 :jint) (a2 :jint) (a3 :jobject)))
(defjava-todo "Ljava/util/Arrays;" "fill" "([Ljava/lang/Object;Ljava/lang/Object;)V" :ret :void :args
  ((a0 :jarray) (a1 :jobject)))
(defjava-todo "Ljava/util/Arrays;" "hashCode" "([B)I" :ret :jint :args ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "hashCode" "([F)I" :ret :jint :args ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "hashCode" "([I)I" :ret :jint :args ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "hashCode" "([Ljava/lang/Object;)I" :ret :jint :args ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "sort" "([I)V" :ret :void :args ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "sort" "([Ljava/lang/Object;)V" :ret :void :args ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "stream" "([I)Ljava/util/stream/IntStream;" :ret :jobject :args
  ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "toString" "([F)Ljava/lang/String;" :ret :jstring :args ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "toString" "([I)Ljava/lang/String;" :ret :jstring :args ((a0 :jarray)))
(defjava-todo "Ljava/util/Arrays;" "toString" "([Ljava/lang/Object;)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jarray)))
(defjava-class "Ljava/util/Base64$Decoder;" :foreign 1)
(defjava-todo "Ljava/util/Base64$Decoder;" "decode" "(Ljava/lang/String;)[B" :ret :jarray :args
  ((a0 :jstring)))
(defjava-class "Ljava/util/Base64$Encoder;" :foreign 1)
(defjava-todo "Ljava/util/Base64$Encoder;" "encodeToString" "([B)Ljava/lang/String;" :ret :jstring :args
  ((a0 :jarray)))
(defjava-todo "Ljava/util/Base64$Encoder;" "withoutPadding" "()Ljava/util/Base64$Encoder;" :ret :jobject :args
  ())
(defjava-class "Ljava/util/Base64;" :foreign 1)
(defjava-todo "Ljava/util/Base64;" "getDecoder" "()Ljava/util/Base64$Decoder;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Base64;" "getEncoder" "()Ljava/util/Base64$Encoder;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Base64;" "getUrlEncoder" "()Ljava/util/Base64$Encoder;" :ret :jobject :args ())
(defjava-class "Ljava/util/BitSet;" :foreign 1)
(defjava-todo "Ljava/util/BitSet;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/BitSet;" "clone" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-todo "Ljava/util/BitSet;" "get" "(I)Z" :ret :jboolean :args ((a0 :jint)))
(defjava-todo "Ljava/util/BitSet;" "nextSetBit" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/util/BitSet;" "set" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-class "Ljava/util/Calendar;" :foreign 1)
(defjava-field "Ljava/util/Calendar;" "DAY_OF_MONTH" "I" :type :jint)
(defjava-field "Ljava/util/Calendar;" "HOUR_OF_DAY" "I" :type :jint)
(defjava-field "Ljava/util/Calendar;" "MINUTE" "I" :type :jint)
(defjava-field "Ljava/util/Calendar;" "MONTH" "I" :type :jint)
(defjava-field "Ljava/util/Calendar;" "SATURDAY" "I" :type :jint)
(defjava-field "Ljava/util/Calendar;" "SUNDAY" "I" :type :jint)
(defjava-field "Ljava/util/Calendar;" "YEAR" "I" :type :jint)
(defjava-todo "Ljava/util/Calendar;" "clear" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/Calendar;" "get" "(I)I" :ret :jint :args ((a0 :jint)))
(defjava-todo "Ljava/util/Calendar;" "getFirstDayOfWeek" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/Calendar;" "getInstance" "()Ljava/util/Calendar;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Calendar;" "getTime" "()Ljava/util/Date;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Calendar;" "getTimeInMillis" "()J" :ret :jlong :args ())
(defjava-todo "Ljava/util/Calendar;" "set" "(III)V" :ret :void :args ((a0 :jint) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/util/Calendar;" "setTimeInMillis" "(J)V" :ret :void :args ((a0 :jlong)))
(defjava-class "Ljava/util/Collection;" :foreign 1)
(defjava-todo "Ljava/util/Collection;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Collection;" "removeIf" "(Ljava/util/function/Predicate;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-class "Ljava/util/Collections;" :foreign 1)
(defjava-todo "Ljava/util/Collections;" "addAll" "(Ljava/util/Collection;[Ljava/lang/Object;)Z" :ret :jboolean
  :args ((a0 :jobject) (a1 :jarray)))
(defjava-todo "Ljava/util/Collections;" "emptyEnumeration" "()Ljava/util/Enumeration;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Collections;" "emptyList" "()Ljava/util/List;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Collections;" "emptyMap" "()Ljava/util/Map;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Collections;" "emptySet" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Collections;" "enumeration" "(Ljava/util/Collection;)Ljava/util/Enumeration;" :ret
  :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/Collections;" "newSetFromMap" "(Ljava/util/Map;)Ljava/util/Set;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/Collections;" "singletonList" "(Ljava/lang/Object;)Ljava/util/List;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Collections;" "sort" "(Ljava/util/List;Ljava/util/Comparator;)V" :ret :void :args
  ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/Collections;" "unmodifiableList" "(Ljava/util/List;)Ljava/util/List;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Collections;" "unmodifiableMap" "(Ljava/util/Map;)Ljava/util/Map;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Collections;" "unmodifiableSet" "(Ljava/util/Set;)Ljava/util/Set;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-class "Ljava/util/Date;" :foreign 1)
(defjava-todo "Ljava/util/Date;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/Date;" "<init>" "(J)V" :ret :void :args ((a0 :jlong)))
(defjava-todo "Ljava/util/Date;" "getTime" "()J" :ret :jlong :args ())
(defjava-class "Ljava/util/GregorianCalendar;" :foreign 1)
(defjava-todo "Ljava/util/GregorianCalendar;" "<init>" "(III)V" :ret :void :args
  ((a0 :jint) (a1 :jint) (a2 :jint)))
(defjava-todo "Ljava/util/GregorianCalendar;" "getTimeInMillis" "()J" :ret :jlong :args ())
(defjava-class "Ljava/util/HashMap;" :foreign 1)
(defjava-todo "Ljava/util/HashMap;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/HashMap;" "<init>" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/util/HashMap;" "<init>" "(Ljava/util/Map;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/HashMap;" "clear" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/HashMap;" "computeIfAbsent"
  "(Ljava/lang/Object;Ljava/util/function/Function;)Ljava/lang/Object;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/HashMap;" "containsKey" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/HashMap;" "entrySet" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/HashMap;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/HashMap;" "getOrDefault" "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/HashMap;" "hashCode" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/HashMap;" "isEmpty" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/HashMap;" "keySet" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/HashMap;" "put" "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;" :ret
  :jobject :args
  ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/HashMap;" "putAll" "(Ljava/util/Map;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/HashMap;" "remove" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/HashMap;" "size" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/HashMap;" "toString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/util/HashMap;" "values" "()Ljava/util/Collection;" :ret :jobject :args ())
(defjava-class "Ljava/util/HashSet;" :foreign 1)
(defjava-todo "Ljava/util/HashSet;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/HashSet;" "<init>" "(Ljava/util/Collection;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/HashSet;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/HashSet;" "clear" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/HashSet;" "contains" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/HashSet;" "isEmpty" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/HashSet;" "remove" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/HashSet;" "stream" "()Ljava/util/stream/Stream;" :ret :jobject :args ())
(defjava-class "Ljava/util/IdentityHashMap;" :foreign 1)
(defjava-todo "Ljava/util/IdentityHashMap;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/IdentityHashMap;" "containsKey" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/IdentityHashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/IdentityHashMap;" "put" "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/IdentityHashMap;" "remove" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-class "Ljava/util/Iterator;" :foreign 1)
(defjava-todo "Ljava/util/Iterator;" "hasNext" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-class "Ljava/util/LinkedHashMap;" :foreign 1)
(defjava-todo "Ljava/util/LinkedHashMap;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/LinkedHashMap;" "<init>" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/util/LinkedHashMap;" "<init>" "(IFZ)V" :ret :void :args
  ((a0 :jint) (a1 :jfloat) (a2 :jboolean)))
(defjava-todo "Ljava/util/LinkedHashMap;" "<init>" "(Ljava/util/Map;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/LinkedHashMap;" "clear" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/LinkedHashMap;" "containsKey" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/LinkedHashMap;" "entrySet" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/LinkedHashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/LinkedHashMap;" "isEmpty" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/LinkedHashMap;" "keySet" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/LinkedHashMap;" "put" "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;" :ret
  :jobject :args
  ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/LinkedHashMap;" "putAll" "(Ljava/util/Map;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/LinkedHashMap;" "remove" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/LinkedHashMap;" "size" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/LinkedHashMap;" "values" "()Ljava/util/Collection;" :ret :jobject :args ())
(defjava-class "Ljava/util/LinkedHashSet;" :foreign 1)
(defjava-todo "Ljava/util/LinkedHashSet;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/LinkedHashSet;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-class "Ljava/util/List;" :foreign 1)
(defjava-todo "Ljava/util/List;" "add" "(ILjava/lang/Object;)V" :ret :void :args ((a0 :jint) (a1 :jobject)))
(defjava-todo "Ljava/util/List;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/List;" "addAll" "(Ljava/util/Collection;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/List;" "clear" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/List;" "contains" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/List;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" :ret :jobject :args ((a0 :jint)))
(defjava-todo "Ljava/util/List;" "hashCode" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/List;" "indexOf" "(Ljava/lang/Object;)I" :ret :jint :args ((a0 :jobject)))
(defjava-todo "Ljava/util/List;" "isEmpty" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;" :ret :jobject :args ())
(defjava-todo "Ljava/util/List;" "of" "()Ljava/util/List;" :ret :jobject :args ())
(defjava-todo "Ljava/util/List;" "of" "(Ljava/lang/Object;)Ljava/util/List;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/List;" "of"
  "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/List;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject) (a2 :jobject) (a3 :jobject)))
(defjava-todo "Ljava/util/List;" "remove" "(I)Ljava/lang/Object;" :ret :jobject :args ((a0 :jint)))
(defjava-todo "Ljava/util/List;" "remove" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/List;" "set" "(ILjava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jint) (a1 :jobject)))
(defjava-todo "Ljava/util/List;" "size" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/List;" "toArray" "()[Ljava/lang/Object;" :ret :jarray :args ())
(defjava-todo "Ljava/util/List;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;" :ret :jarray :args
  ((a0 :jarray)))
(defjava-class "Ljava/util/Locale$Builder;" :foreign 1)
(defjava-todo "Ljava/util/Locale$Builder;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/Locale$Builder;" "build" "()Ljava/util/Locale;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Locale$Builder;" "setLanguage" "(Ljava/lang/String;)Ljava/util/Locale$Builder;" :ret
  :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/util/Locale$Builder;" "setLocale" "(Ljava/util/Locale;)Ljava/util/Locale$Builder;" :ret
  :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/Locale$Builder;" "setRegion" "(Ljava/lang/String;)Ljava/util/Locale$Builder;" :ret
  :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/util/Locale$Builder;" "setScript" "(Ljava/lang/String;)Ljava/util/Locale$Builder;" :ret
  :jobject :args
  ((a0 :jstring)))
(defjava-class "Ljava/util/Locale;" :foreign 1)
(defjava-field "Ljava/util/Locale;" "CHINESE" "Ljava/util/Locale;" :type :jobject)
(defjava-field "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;" :type :jobject)
(defjava-field "Ljava/util/Locale;" "JAPANESE" "Ljava/util/Locale;" :type :jobject)
(defjava-field "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;" :type :jobject)
(defjava-field "Ljava/util/Locale;" "US" "Ljava/util/Locale;" :type :jobject)
(defjava-todo "Ljava/util/Locale;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Locale;" "forLanguageTag" "(Ljava/lang/String;)Ljava/util/Locale;" :ret :jobject
  :args ((a0 :jstring)))
(defjava-todo "Ljava/util/Locale;" "getCountry" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Locale;" "getDisplayName" "(Ljava/util/Locale;)Ljava/lang/String;" :ret :jstring
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Locale;" "getLanguage" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/util/Locale;" "getScript" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/util/Locale;" "getVariant" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/util/Locale;" "hashCode" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/Locale;" "setDefault" "(Ljava/util/Locale;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Locale;" "toLanguageTag" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/util/Locale;" "toString" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-class "Ljava/util/Map$Entry;" :foreign 1)
(defjava-todo "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-class "Ljava/util/Map;" :foreign 1)
(defjava-todo "Ljava/util/Map;" "clear" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/Map;" "computeIfAbsent"
  "(Ljava/lang/Object;Ljava/util/function/Function;)Ljava/lang/Object;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/Map;" "containsKey" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Map;" "containsValue" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Map;" "copyOf" "(Ljava/util/Map;)Ljava/util/Map;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/Map;" "entry" "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;" :ret
  :jobject :args
  ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/Map;" "entrySet" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Map;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/Map;" "isEmpty" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/Map;" "keySet" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Map;" "of" "()Ljava/util/Map;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Map;" "ofEntries" "([Ljava/util/Map$Entry;)Ljava/util/Map;" :ret :jobject :args
  ((a0 :jarray)))
(defjava-todo "Ljava/util/Map;" "put" "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/Map;" "putAll" "(Ljava/util/Map;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Map;" "putIfAbsent" "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;" :ret
  :jobject :args
  ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/Map;" "remove" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/Map;" "size" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/Map;" "values" "()Ljava/util/Collection;" :ret :jobject :args ())
(defjava-class "Ljava/util/NoSuchElementException;" :foreign 1)
(defjava-todo "Ljava/util/NoSuchElementException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((a0 :jstring)))
(defjava-class "Ljava/util/Objects;" :foreign 1)
(defjava-todo "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z" :ret :jboolean :args
  ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I" :ret :jint :args ((a0 :jarray)))
(defjava-todo "Ljava/util/Objects;" "hashCode" "(Ljava/lang/Object;)I" :ret :jint :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Objects;" "requireNonNull" "(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jstring)))
(defjava-class "Ljava/util/Optional;" :foreign 1)
(defjava-todo "Ljava/util/Optional;" "map" "(Ljava/util/function/Function;)Ljava/util/Optional;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Optional;" "orElse" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-class "Ljava/util/Set;" :foreign 1)
(defjava-todo "Ljava/util/Set;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Set;" "contains" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Set;" "copyOf" "(Ljava/util/Collection;)Ljava/util/Set;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/Set;" "hashCode" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/Set;" "isEmpty" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Set;" "of" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/Set;" "of" "(Ljava/lang/Object;)Ljava/util/Set;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/Set;" "of"
  "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Set;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject) (a2 :jobject) (a3 :jobject) (a4 :jobject)))
(defjava-todo "Ljava/util/Set;" "of"
  "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Set;"
  :ret :jobject
  :args ((a0 :jobject)
          (a1 :jobject)
          (a2 :jobject)
          (a3 :jobject)
          (a4 :jobject)
          (a5 :jobject)
          (a6 :jobject)
          (a7 :jobject)
          (a8 :jobject)
          (a9 :jobject)))
(defjava-todo "Ljava/util/Set;" "remove" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/Set;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;" :ret :jarray :args
  ((a0 :jarray)))
(defjava-class "Ljava/util/TimeZone;" :foreign 1)
(defjava-todo "Ljava/util/TimeZone;" "getTimeZone" "(Ljava/lang/String;)Ljava/util/TimeZone;" :ret :jobject
  :args ((a0 :jstring)))
(defjava-class "Ljava/util/TreeMap;" :foreign 1)
(defjava-todo "Ljava/util/TreeMap;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/TreeMap;" "computeIfAbsent"
  "(Ljava/lang/Object;Ljava/util/function/Function;)Ljava/lang/Object;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/TreeMap;" "entrySet" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/TreeMap;" "isEmpty" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/TreeMap;" "size" "()I" :ret :jint :args ())
(defjava-class "Ljava/util/TreeSet;" :foreign 1)
(defjava-todo "Ljava/util/TreeSet;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/TreeSet;" "<init>" "(Ljava/util/SortedSet;)V" :ret :void :args ((a0 :jobject)))
(defjava-todo "Ljava/util/TreeSet;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/TreeSet;" "contains" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/TreeSet;" "remove" "(Ljava/lang/Object;)Z" :ret :jboolean :args ((a0 :jobject)))
(defjava-todo "Ljava/util/TreeSet;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;" :ret :jarray :args
  ((a0 :jarray)))
(defjava-class "Ljava/util/UUID;" :foreign 1)
(defjava-todo "Ljava/util/UUID;" "fromString" "(Ljava/lang/String;)Ljava/util/UUID;" :ret :jobject :args
  ((a0 :jstring)))
(defjava-class "Ljava/util/WeakHashMap;" :foreign 1)
(defjava-todo "Ljava/util/WeakHashMap;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/WeakHashMap;" "computeIfAbsent"
  "(Ljava/lang/Object;Ljava/util/function/Function;)Ljava/lang/Object;"
  :ret :jobject
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/WeakHashMap;" "keySet" "()Ljava/util/Set;" :ret :jobject :args ())
(defjava-todo "Ljava/util/WeakHashMap;" "put" "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;" :ret
  :jobject :args
  ((a0 :jobject) (a1 :jobject)))
(defjava-todo "Ljava/util/WeakHashMap;" "remove" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jobject)))
(defjava-class "Ljava/util/concurrent/ConcurrentHashMap;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/ConcurrentHashMap;" "newKeySet"
  "()Ljava/util/concurrent/ConcurrentHashMap$KeySetView;"
  :ret :jobject
  :args ())
(defjava-class "Ljava/util/concurrent/ConcurrentLinkedQueue;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/ConcurrentLinkedQueue;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/concurrent/ConcurrentLinkedQueue;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/concurrent/ConcurrentLinkedQueue;" "poll" "()Ljava/lang/Object;" :ret :jobject :args
  ())
(defjava-class "Ljava/util/concurrent/CopyOnWriteArrayList;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/CopyOnWriteArrayList;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/concurrent/CopyOnWriteArrayList;" "add" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/concurrent/CopyOnWriteArrayList;" "addAll" "(Ljava/util/Collection;)Z" :ret :jboolean
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/concurrent/CopyOnWriteArrayList;" "iterator" "()Ljava/util/Iterator;" :ret :jobject
  :args ())
(defjava-todo "Ljava/util/concurrent/CopyOnWriteArrayList;" "remove" "(Ljava/lang/Object;)Z" :ret :jboolean
  :args ((a0 :jobject)))
(defjava-class "Ljava/util/concurrent/Executor;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/util/concurrent/ExecutorService;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/ExecutorService;" "execute" "(Ljava/lang/Runnable;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-todo "Ljava/util/concurrent/ExecutorService;" "shutdown" "()V" :ret :void :args ())
(defjava-class "Ljava/util/concurrent/Executors;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/Executors;" "newCachedThreadPool"
  "(Ljava/util/concurrent/ThreadFactory;)Ljava/util/concurrent/ExecutorService;"
  :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/concurrent/Executors;" "newSingleThreadExecutor"
  "(Ljava/util/concurrent/ThreadFactory;)Ljava/util/concurrent/ExecutorService;"
  :ret :jobject
  :args ((a0 :jobject)))
(defjava-class "Ljava/util/concurrent/FutureTask;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/FutureTask;" "<init>" "(Ljava/util/concurrent/Callable;)V" :ret :void
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/concurrent/FutureTask;" "cancel" "(Z)Z" :ret :jboolean :args ((a0 :jboolean)))
(defjava-todo "Ljava/util/concurrent/FutureTask;" "get" "()Ljava/lang/Object;" :ret :jobject :args ())
(defjava-todo "Ljava/util/concurrent/FutureTask;" "get" "(JLjava/util/concurrent/TimeUnit;)Ljava/lang/Object;"
  :ret :jobject
  :args ((a0 :jlong) (a1 :jobject)))
(defjava-class "Ljava/util/concurrent/atomic/AtomicBoolean;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/atomic/AtomicBoolean;" "<init>" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/concurrent/atomic/AtomicBoolean;" "compareAndSet" "(ZZ)Z" :ret :jboolean :args
  ((a0 :jboolean) (a1 :jboolean)))
(defjava-todo "Ljava/util/concurrent/atomic/AtomicBoolean;" "get" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/concurrent/atomic/AtomicBoolean;" "set" "(Z)V" :ret :void :args ((a0 :jboolean)))
(defjava-class "Ljava/util/concurrent/atomic/AtomicInteger;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/atomic/AtomicInteger;" "<init>" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/util/concurrent/atomic/AtomicInteger;" "getAndIncrement" "()I" :ret :jint :args ())
(defjava-class "Ljava/util/concurrent/locks/ReentrantLock;" :foreign 1)
(defjava-todo "Ljava/util/concurrent/locks/ReentrantLock;" "<init>" "(Z)V" :ret :void :args ((a0 :jboolean)))
(defjava-todo "Ljava/util/concurrent/locks/ReentrantLock;" "isHeldByCurrentThread" "()Z" :ret :jboolean :args
  ())
(defjava-todo "Ljava/util/concurrent/locks/ReentrantLock;" "isLocked" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/concurrent/locks/ReentrantLock;" "lock" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/concurrent/locks/ReentrantLock;" "unlock" "()V" :ret :void :args ())
(defjava-class "Ljava/util/function/BiConsumer;" :foreign 1)
(defjava-todo "Ljava/util/function/BiConsumer;" "accept" "(Ljava/lang/Object;Ljava/lang/Object;)V" :ret :void
  :args ((a0 :jobject) (a1 :jobject)))
(defjava-class "Ljava/util/function/Consumer;" :foreign 1)
(defjava-todo "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V" :ret :void :args
  ((a0 :jobject)))
(defjava-class "Ljava/util/function/Function;" :foreign 1)
(defjava-todo "Ljava/util/function/Function;" "apply" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-class "Ljava/util/function/IntFunction;" :foreign 1)
(defjava-todo "Ljava/util/function/IntFunction;" "apply" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jint)))
(defjava-class "Ljava/util/function/LongFunction;" :foreign 1)
(defjava-todo "Ljava/util/function/LongFunction;" "apply" "(J)Ljava/lang/Object;" :ret :jobject :args
  ((a0 :jlong)))
(defjava-class "Ljava/util/regex/Matcher;" :foreign 1)
(defjava-todo "Ljava/util/regex/Matcher;" "end" "()I" :ret :jint :args ())
(defjava-todo "Ljava/util/regex/Matcher;" "find" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/regex/Matcher;" "group" "()Ljava/lang/String;" :ret :jstring :args ())
(defjava-todo "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;" :ret :jstring :args ((a0 :jint)))
(defjava-todo "Ljava/util/regex/Matcher;" "start" "()I" :ret :jint :args ())
(defjava-class "Ljava/util/regex/Pattern;" :foreign 1)
(defjava-field "Ljava/util/regex/Pattern;" "CASE_INSENSITIVE" "I" :type :jint)
(defjava-todo "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;" :ret
  :jobject :args
  ((a0 :jstring)))
(defjava-todo "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;I)Ljava/util/regex/Pattern;" :ret
  :jobject :args
  ((a0 :jstring) (a1 :jint)))
(defjava-todo "Ljava/util/regex/Pattern;" "matcher" "(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;" :ret
  :jobject :args
  ((a0 :jobject)))
(defjava-class "Ljava/util/stream/IntStream;" :foreign 1)
(defjava-todo "Ljava/util/stream/IntStream;" "allMatch" "(Ljava/util/function/IntPredicate;)Z" :ret :jboolean
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/stream/IntStream;" "distinct" "()Ljava/util/stream/IntStream;" :ret :jobject :args
  ())
(defjava-todo "Ljava/util/stream/IntStream;" "filter"
  "(Ljava/util/function/IntPredicate;)Ljava/util/stream/IntStream;"
  :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/stream/IntStream;" "toArray" "()[I" :ret :jarray :args ())
(defjava-class "Ljava/util/stream/Stream;" :foreign 1)
(defjava-todo "Ljava/util/stream/Stream;" "findFirst" "()Ljava/util/Optional;" :ret :jobject :args ())
(defjava-todo "Ljava/util/stream/Stream;" "mapToInt"
  "(Ljava/util/function/ToIntFunction;)Ljava/util/stream/IntStream;"
  :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/stream/Stream;" "of" "(Ljava/lang/Object;)Ljava/util/stream/Stream;" :ret :jobject
  :args ((a0 :jobject)))
(defjava-todo "Ljava/util/stream/Stream;" "skip" "(J)Ljava/util/stream/Stream;" :ret :jobject :args
  ((a0 :jlong)))
(defjava-class "Ljava/util/zip/Deflater;" :foreign 1)
(defjava-field "Ljava/util/zip/Deflater;" "BEST_COMPRESSION" "I" :type :jint)
(defjava-todo "Ljava/util/zip/Deflater;" "<init>" "(I)V" :ret :void :args ((a0 :jint)))
(defjava-todo "Ljava/util/zip/Deflater;" "deflate" "([B)I" :ret :jint :args ((a0 :jarray)))
(defjava-todo "Ljava/util/zip/Deflater;" "end" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/zip/Deflater;" "finish" "()V" :ret :void :args ())
(defjava-todo "Ljava/util/zip/Deflater;" "finished" "()Z" :ret :jboolean :args ())
(defjava-todo "Ljava/util/zip/Deflater;" "setInput" "([B)V" :ret :void :args ((a0 :jarray)))
(defjava-class "Ljava/util/zip/ZipEntry;" :foreign 1)
(defjava-todo "Ljava/util/zip/ZipEntry;" "isDirectory" "()Z" :ret :jboolean :args ())
(defjava-class "Ljava/util/zip/ZipFile;" :foreign 1)
(defjava-todo "Ljava/util/zip/ZipFile;" "<init>" "(Ljava/lang/String;)V" :ret :void :args ((a0 :jstring)))
(defjava-todo "Ljava/util/zip/ZipFile;" "getEntry" "(Ljava/lang/String;)Ljava/util/zip/ZipEntry;" :ret :jobject
  :args ((a0 :jstring)))
(defjava-todo "Ljava/util/zip/ZipFile;" "getName" "()Ljava/lang/String;" :ret :jstring :args ())
