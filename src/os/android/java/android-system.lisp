;;;; android-system.lisp - Java classes of android-system, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/system/ErrnoException;" :super "Ljava/lang/Exception;" :access
  (:public :final)
  :source "android/system/ErrnoException.java")
(defjava-field "Landroid/system/ErrnoException;" "errno" "I" :type :jint :access (:public :final))
(defjava-field "Landroid/system/ErrnoException;" "functionName" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((function-name :jstring) (errno :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          function-name)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " failed: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          errno)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
    (dex-iput-object this "Landroid/system/ErrnoException;" "functionName" "Ljava/lang/String;" function-name)
    (dex-iput this "Landroid/system/ErrnoException;" "errno" "I" errno)))
(defjava "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;ILjava/lang/Throwable;)V" :ret :void
  :args ((function-name :jstring) (errno :jint) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V" function-name
      errno)
    (dex-invoke-virtual this "Landroid/system/ErrnoException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava-class "Landroid/system/Os;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/system/Os.java")
(defjava "Landroid/system/Os;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/system/Os;" "stat" "(Ljava/lang/String;)Landroid/system/StructStat;" :ret :jobject :args
  ((path :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/system/Os;" "stat" "(Ljava/nio/file/Path;Z)Landroid/system/StructStat;"
        (dex-invoke-static "Ljava/nio/file/Paths;" "get"
          "(Ljava/lang/String;[Ljava/lang/String;)Ljava/nio/file/Path;"
          path
          (let ((%varargs-1 (dex-new-array "[Ljava/lang/String;" 0))) %varargs-1))
        1))))
(defjava "Landroid/system/Os;" "lstat" "(Ljava/lang/String;)Landroid/system/StructStat;" :ret :jobject :args
  ((path :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/system/Os;" "stat" "(Ljava/nio/file/Path;Z)Landroid/system/StructStat;"
        (dex-invoke-static "Ljava/nio/file/Paths;" "get"
          "(Ljava/lang/String;[Ljava/lang/String;)Ljava/nio/file/Path;"
          path
          (let ((%varargs-1 (dex-new-array "[Ljava/lang/String;" 0))) %varargs-1))
        0))))
(defjava "Landroid/system/Os;" "dup" "(Ljava/io/FileDescriptor;)Ljava/io/FileDescriptor;" :ret :jobject :args
  ((old-fd :jobject))
  :access (:public :static)
  (block method
    (let
      ((fd (dex-invoke-static "Lsnx/android/os/Fds;" "dup" "(I)I" (dex-invoke-static "Lsnx/android/os/Fds;" "of" "(Ljava/io/FileDescriptor;)I" old-fd))))
      (when
        (dex-if-ltz fd)
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Landroid/system/ErrnoException;")))
            (dex-invoke-direct %new-1 "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V"
              (dex-const-string "dup")
              (dex-neg-int fd))
            %new-1)))
      (return-from method (dex-invoke-static "Lsnx/android/os/Fds;" "wrap" "(I)Ljava/io/FileDescriptor;" fd)))))
(defjava "Landroid/system/Os;" "lseek" "(Ljava/io/FileDescriptor;JI)J" :ret :jlong :args
  ((fd :jobject) (offset :jlong) (whence :jint))
  :access (:public :static)
  (block method
    (dex-try
      (let
        ((ch (dex-invoke-virtual (let ((%new-1 (dex-new-instance "Ljava/io/FileInputStream;"))) (dex-invoke-direct %new-1 "Ljava/io/FileInputStream;" "<init>" "(Ljava/io/FileDescriptor;)V" fd) %new-1) "Ljava/io/FileInputStream;" "getChannel" "()Ljava/nio/channels/FileChannel;")))
        (let
          ((to (if (dex-if-eq whence (dex-sget "Landroid/system/OsConstants;" "SEEK_SET" "I")) offset (if (dex-if-eq whence (dex-sget "Landroid/system/OsConstants;" "SEEK_CUR" "I")) (dex-add-long (dex-invoke-virtual ch "Ljava/nio/channels/FileChannel;" "position" "()J") offset) (dex-add-long (dex-invoke-virtual ch "Ljava/nio/channels/FileChannel;" "size" "()J") offset)))))
          (dex-invoke-virtual ch "Ljava/nio/channels/FileChannel;" "position"
            "(J)Ljava/nio/channels/FileChannel;"
            to)
          (return-from method to)))
      (:catch
        ("Ljava/io/IOException;")
        e
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Landroid/system/ErrnoException;")))
            (dex-invoke-direct %new-2 "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V"
              (dex-const-string "lseek")
              (dex-sget "Landroid/system/OsConstants;" "EINVAL" "I"))
            %new-2))))))
(defjava "Landroid/system/Os;" "fstat" "(Ljava/io/FileDescriptor;)Landroid/system/StructStat;" :ret :jobject
  :args ((fd :jobject))
  :access (:public :static)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Landroid/system/ErrnoException;")))
        (dex-invoke-direct %new-1 "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "fstat")
          (dex-sget "Landroid/system/OsConstants;" "ENOSYS" "I"))
        %new-1))))
(defjava "Landroid/system/Os;" "stat" "(Ljava/nio/file/Path;Z)Landroid/system/StructStat;" :ret :jobject :args
  ((p :jobject) (follow :jboolean))
  :access (:private :static)
  (block method
    (let
      ((o (if (dex-if-nez follow) (dex-new-array "[Ljava/nio/file/LinkOption;" 0) (let ((%array-1 (dex-new-array "[Ljava/nio/file/LinkOption;" 1))) (dex-aput-object %array-1 0 (dex-sget-object "Ljava/nio/file/LinkOption;" "NOFOLLOW_LINKS" "Ljava/nio/file/LinkOption;")) %array-1))))
      (when
        (not
          (dex-if-nez
            (dex-invoke-static "Ljava/nio/file/Files;" "exists"
              "(Ljava/nio/file/Path;[Ljava/nio/file/LinkOption;)Z"
              p
              o)))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Landroid/system/ErrnoException;")))
            (dex-invoke-direct %new-2 "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V"
              (dex-const-string "stat")
              (dex-sget "Landroid/system/OsConstants;" "ENOENT" "I"))
            %new-2)))
      (dex-try
        (let
          ((size (if (dex-if-nez (dex-invoke-static "Ljava/nio/file/Files;" "isDirectory" "(Ljava/nio/file/Path;[Ljava/nio/file/LinkOption;)Z" p o)) (dex-int-to-long 4096) (dex-invoke-static "Ljava/nio/file/Files;" "size" "(Ljava/nio/file/Path;)J" p))))
          (let
            ((mtime (dex-div-long (dex-invoke-virtual (dex-invoke-static "Ljava/nio/file/Files;" "getLastModifiedTime" "(Ljava/nio/file/Path;[Ljava/nio/file/LinkOption;)Ljava/nio/file/attribute/FileTime;" p o) "Ljava/nio/file/attribute/FileTime;" "toMillis" "()J") (dex-int-to-long 1000))))
            (let
              ((mode (dex-or-int (if (and (dex-if-nez (dex-invoke-static "Ljava/nio/file/Files;" "isSymbolicLink" "(Ljava/nio/file/Path;)Z" p)) (not (dex-if-nez follow))) (dex-sget "Landroid/system/OsConstants;" "S_IFLNK" "I") (if (dex-if-nez (dex-invoke-static "Ljava/nio/file/Files;" "isDirectory" "(Ljava/nio/file/Path;[Ljava/nio/file/LinkOption;)Z" p o)) (dex-sget "Landroid/system/OsConstants;" "S_IFDIR" "I") (dex-sget "Landroid/system/OsConstants;" "S_IFREG" "I"))) 384)))
              (return-from method
                (let
                  ((%new-3 (dex-new-instance "Landroid/system/StructStat;")))
                  (dex-invoke-direct %new-3 "Landroid/system/StructStat;" "<init>" "(JJIJIIJJJJJJJ)V"
                    (dex-int-to-long 0)
                    (dex-int-to-long 0)
                    mode
                    (dex-int-to-long 1)
                    (dex-invoke-static "Landroid/os/Process;" "myUid" "()I")
                    (dex-invoke-static "Landroid/os/Process;" "myUid" "()I")
                    (dex-int-to-long 0)
                    size
                    mtime
                    mtime
                    mtime
                    (dex-int-to-long 4096)
                    (dex-div-long (dex-add-long size (dex-int-to-long 511)) (dex-int-to-long 512)))
                  %new-3)))))
        (:catch
          ("Ljava/io/IOException;")
          e
          (dex-throw
            (let
              ((%new-4 (dex-new-instance "Landroid/system/ErrnoException;")))
              (dex-invoke-direct %new-4 "Landroid/system/ErrnoException;" "<init>"
                "(Ljava/lang/String;ILjava/lang/Throwable;)V"
                (dex-const-string "stat")
                (dex-sget "Landroid/system/OsConstants;" "EIO" "I")
                e)
              %new-4)))))))
(defjava "Landroid/system/Os;" "remove" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public :static)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (let
              ((%new-1 (dex-new-instance "Ljava/io/File;")))
              (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" path)
              %new-1)
            "Ljava/io/File;"
            "delete"
            "()Z")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/system/ErrnoException;")))
          (dex-invoke-direct %new-2 "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V"
            (dex-const-string "remove")
            (dex-sget "Landroid/system/OsConstants;" "ENOENT" "I"))
          %new-2)))))
(defjava "Landroid/system/Os;" "rename" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((old-path :jstring) (new-path :jstring))
  :access (:public :static)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (let
              ((%new-2 (dex-new-instance "Ljava/io/File;")))
              (dex-invoke-direct %new-2 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" old-path)
              %new-2)
            "Ljava/io/File;"
            "renameTo"
            "(Ljava/io/File;)Z"
            (let
              ((%new-1 (dex-new-instance "Ljava/io/File;")))
              (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" new-path)
              %new-1))))
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Landroid/system/ErrnoException;")))
          (dex-invoke-direct %new-3 "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V"
            (dex-const-string "rename")
            (dex-sget "Landroid/system/OsConstants;" "EIO" "I"))
          %new-3)))))
(defjava "Landroid/system/Os;" "mkdir" "(Ljava/lang/String;I)V" :ret :void :args
  ((path :jstring) (mode :jint))
  :access (:public :static)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (let
              ((%new-1 (dex-new-instance "Ljava/io/File;")))
              (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" path)
              %new-1)
            "Ljava/io/File;"
            "mkdir"
            "()Z")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/system/ErrnoException;")))
          (dex-invoke-direct %new-2 "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V"
            (dex-const-string "mkdir")
            (dex-sget "Landroid/system/OsConstants;" "EEXIST" "I"))
          %new-2)))))
(defjava "Landroid/system/Os;" "symlink" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((old-path :jstring) (new-path :jstring))
  :access (:public :static)
  (block method
    (dex-try
      (dex-invoke-static "Ljava/nio/file/Files;" "createSymbolicLink"
        "(Ljava/nio/file/Path;Ljava/nio/file/Path;[Ljava/nio/file/attribute/FileAttribute;)Ljava/nio/file/Path;"
        (dex-invoke-static "Ljava/nio/file/Paths;" "get"
          "(Ljava/lang/String;[Ljava/lang/String;)Ljava/nio/file/Path;"
          new-path
          (let ((%varargs-1 (dex-new-array "[Ljava/lang/String;" 0))) %varargs-1))
        (dex-invoke-static "Ljava/nio/file/Paths;" "get"
          "(Ljava/lang/String;[Ljava/lang/String;)Ljava/nio/file/Path;"
          old-path
          (let ((%varargs-2 (dex-new-array "[Ljava/lang/String;" 0))) %varargs-2))
        (let ((%varargs-3 (dex-new-array "[Ljava/nio/file/attribute/FileAttribute;" 0))) %varargs-3))
      (:catch
        ("Ljava/io/IOException;")
        e
        (dex-throw
          (let
            ((%new-4 (dex-new-instance "Landroid/system/ErrnoException;")))
            (dex-invoke-direct %new-4 "Landroid/system/ErrnoException;" "<init>"
              "(Ljava/lang/String;ILjava/lang/Throwable;)V"
              (dex-const-string "symlink")
              (dex-sget "Landroid/system/OsConstants;" "EIO" "I")
              e)
            %new-4))))))
(defjava "Landroid/system/Os;" "readlink" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((path :jstring))
  :access (:public :static)
  (block method
    (dex-try
      (return-from method
        (dex-invoke-interface
          (dex-invoke-static "Ljava/nio/file/Files;" "readSymbolicLink"
            "(Ljava/nio/file/Path;)Ljava/nio/file/Path;"
            (dex-invoke-static "Ljava/nio/file/Paths;" "get"
              "(Ljava/lang/String;[Ljava/lang/String;)Ljava/nio/file/Path;"
              path
              (let ((%varargs-1 (dex-new-array "[Ljava/lang/String;" 0))) %varargs-1)))
          "Ljava/nio/file/Path;"
          "toString"
          "()Ljava/lang/String;"))
      (:catch
        ("Ljava/io/IOException;")
        e
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Landroid/system/ErrnoException;")))
            (dex-invoke-direct %new-2 "Landroid/system/ErrnoException;" "<init>"
              "(Ljava/lang/String;ILjava/lang/Throwable;)V"
              (dex-const-string "readlink")
              (dex-sget "Landroid/system/OsConstants;" "EINVAL" "I")
              e)
            %new-2))))))
(defjava "Landroid/system/Os;" "access" "(Ljava/lang/String;I)Z" :ret :jboolean :args
  ((path :jstring) (mode :jint))
  :access (:public :static)
  (block method
    (let
      ((f (let ((%new-1 (dex-new-instance "Ljava/io/File;"))) (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" path) %new-1)))
      (when
        (not (dex-if-nez (dex-invoke-virtual f "Ljava/io/File;" "exists" "()Z")))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Landroid/system/ErrnoException;")))
            (dex-invoke-direct %new-2 "Landroid/system/ErrnoException;" "<init>" "(Ljava/lang/String;I)V"
              (dex-const-string "access")
              (dex-sget "Landroid/system/OsConstants;" "ENOENT" "I"))
            %new-2)))
      (return-from method 1))))
(defjava "Landroid/system/Os;" "chmod" "(Ljava/lang/String;I)V" :ret :void :args
  ((path :jstring) (mode :jint))
  :access (:public :static)
  (block method))
(defjava "Landroid/system/Os;" "sysconf" "(I)J" :ret :jlong :args
  ((name :jint))
  :access (:public :static)
  (block method
    (when
      (dex-if-eq name (dex-sget "Landroid/system/OsConstants;" "_SC_PAGESIZE" "I"))
      (return-from method (dex-int-to-long 4096)))
    (when
      (dex-if-eq name (dex-sget "Landroid/system/OsConstants;" "_SC_CLK_TCK" "I"))
      (return-from method (dex-int-to-long 100)))
    (when
      (or
        (dex-if-eq name (dex-sget "Landroid/system/OsConstants;" "_SC_NPROCESSORS_CONF" "I"))
        (dex-if-eq name (dex-sget "Landroid/system/OsConstants;" "_SC_NPROCESSORS_ONLN" "I")))
      (return-from method
        (dex-int-to-long
          (dex-invoke-virtual
            (dex-invoke-static "Ljava/lang/Runtime;" "getRuntime" "()Ljava/lang/Runtime;")
            "Ljava/lang/Runtime;"
            "availableProcessors"
            "()I"))))
    (return-from method (dex-int-to-long -1))))
(defjava "Landroid/system/Os;" "getpid" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-invoke-static "Landroid/os/Process;" "myPid" "()I"))))
(defjava "Landroid/system/Os;" "gettid" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-invoke-static "Landroid/os/Process;" "myTid" "()I"))))
(defjava "Landroid/system/Os;" "getuid" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-invoke-static "Landroid/os/Process;" "myUid" "()I"))))
(defjava "Landroid/system/Os;" "getenv" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/System;" "getenv" "(Ljava/lang/String;)Ljava/lang/String;" name))))
(defjava "Landroid/system/Os;" "setenv" "(Ljava/lang/String;Ljava/lang/String;Z)V" :ret :void :args
  ((name :jstring) (value :jstring) (overwrite :jboolean))
  :access (:public :static)
  (block method))
(defjava "Landroid/system/Os;" "fsync" "(Ljava/io/FileDescriptor;)V" :ret :void :args
  ((fd :jobject))
  :access (:public :static)
  (block method
    (dex-try
      (dex-invoke-virtual fd "Ljava/io/FileDescriptor;" "sync" "()V")
      (:catch
        ("Ljava/io/SyncFailedException;")
        e
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Landroid/system/ErrnoException;")))
            (dex-invoke-direct %new-1 "Landroid/system/ErrnoException;" "<init>"
              "(Ljava/lang/String;ILjava/lang/Throwable;)V"
              (dex-const-string "fsync")
              (dex-sget "Landroid/system/OsConstants;" "EIO" "I")
              e)
            %new-1))))))
(defjava "Landroid/system/Os;" "close" "(Ljava/io/FileDescriptor;)V" :ret :void :args
  ((fd :jobject))
  :access (:public :static)
  (block method))
(defjava-class "Landroid/system/OsConstants;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/system/OsConstants.java")
(defjava-field "Landroid/system/OsConstants;" "ENOENT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/system/OsConstants;" "EINTR" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/system/OsConstants;" "EIO" "I" :type :jint :access (:public :static :final) :value 5)
(defjava-field "Landroid/system/OsConstants;" "EBADF" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/system/OsConstants;" "EAGAIN" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/system/OsConstants;" "ENOMEM" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/system/OsConstants;" "EACCES" "I" :type :jint :access
  (:public :static :final)
  :value 13)
(defjava-field "Landroid/system/OsConstants;" "EEXIST" "I" :type :jint :access
  (:public :static :final)
  :value 17)
(defjava-field "Landroid/system/OsConstants;" "ENOTDIR" "I" :type :jint :access
  (:public :static :final)
  :value 20)
(defjava-field "Landroid/system/OsConstants;" "EISDIR" "I" :type :jint :access
  (:public :static :final)
  :value 21)
(defjava-field "Landroid/system/OsConstants;" "EINVAL" "I" :type :jint :access
  (:public :static :final)
  :value 22)
(defjava-field "Landroid/system/OsConstants;" "ENOSPC" "I" :type :jint :access
  (:public :static :final)
  :value 28)
(defjava-field "Landroid/system/OsConstants;" "ESPIPE" "I" :type :jint :access
  (:public :static :final)
  :value 29)
(defjava-field "Landroid/system/OsConstants;" "EROFS" "I" :type :jint :access
  (:public :static :final)
  :value 30)
(defjava-field "Landroid/system/OsConstants;" "ENOSYS" "I" :type :jint :access
  (:public :static :final)
  :value 38)
(defjava-field "Landroid/system/OsConstants;" "ENOTEMPTY" "I" :type :jint :access
  (:public :static :final)
  :value 39)
(defjava-field "Landroid/system/OsConstants;" "O_RDONLY" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/system/OsConstants;" "O_WRONLY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/system/OsConstants;" "O_RDWR" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/system/OsConstants;" "O_CREAT" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/system/OsConstants;" "O_EXCL" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/system/OsConstants;" "O_TRUNC" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/system/OsConstants;" "O_APPEND" "I" :type :jint :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/system/OsConstants;" "SEEK_SET" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/system/OsConstants;" "SEEK_CUR" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/system/OsConstants;" "SEEK_END" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/system/OsConstants;" "AF_UNSPEC" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/system/OsConstants;" "AF_UNIX" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/system/OsConstants;" "AF_INET" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/system/OsConstants;" "AF_INET6" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/system/OsConstants;" "S_IFMT" "I" :type :jint :access
  (:public :static :final)
  :value 61440)
(defjava-field "Landroid/system/OsConstants;" "S_IFREG" "I" :type :jint :access
  (:public :static :final)
  :value 32768)
(defjava-field "Landroid/system/OsConstants;" "S_IFDIR" "I" :type :jint :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/system/OsConstants;" "S_IFLNK" "I" :type :jint :access
  (:public :static :final)
  :value 40960)
(defjava-field "Landroid/system/OsConstants;" "S_IRWXU" "I" :type :jint :access
  (:public :static :final)
  :value 448)
(defjava-field "Landroid/system/OsConstants;" "S_IRUSR" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/system/OsConstants;" "S_IWUSR" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/system/OsConstants;" "S_IXUSR" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/system/OsConstants;" "F_OK" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/system/OsConstants;" "R_OK" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/system/OsConstants;" "W_OK" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/system/OsConstants;" "X_OK" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/system/OsConstants;" "_SC_PAGESIZE" "I" :type :jint :access
  (:public :static :final)
  :value 39)
(defjava-field "Landroid/system/OsConstants;" "_SC_PAGE_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 39)
(defjava-field "Landroid/system/OsConstants;" "_SC_CLK_TCK" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/system/OsConstants;" "_SC_NPROCESSORS_CONF" "I" :type :jint :access
  (:public :static :final)
  :value 83)
(defjava-field "Landroid/system/OsConstants;" "_SC_NPROCESSORS_ONLN" "I" :type :jint :access
  (:public :static :final)
  :value 84)
(defjava-field "Landroid/system/OsConstants;" "PROT_READ" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/system/OsConstants;" "PROT_WRITE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/system/OsConstants;" "PROT_EXEC" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/system/OsConstants;" "MAP_SHARED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/system/OsConstants;" "MAP_PRIVATE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/system/OsConstants;" "SIGKILL" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/system/OsConstants;" "SIGTERM" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava "Landroid/system/OsConstants;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/system/OsConstants;" "S_ISDIR" "(I)Z" :ret :jboolean :args
  ((mode :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-eq
          (dex-and-int mode (dex-sget "Landroid/system/OsConstants;" "S_IFMT" "I"))
          (dex-sget "Landroid/system/OsConstants;" "S_IFDIR" "I"))))))
(defjava "Landroid/system/OsConstants;" "S_ISREG" "(I)Z" :ret :jboolean :args
  ((mode :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-eq
          (dex-and-int mode (dex-sget "Landroid/system/OsConstants;" "S_IFMT" "I"))
          (dex-sget "Landroid/system/OsConstants;" "S_IFREG" "I"))))))
(defjava "Landroid/system/OsConstants;" "S_ISLNK" "(I)Z" :ret :jboolean :args
  ((mode :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-eq
          (dex-and-int mode (dex-sget "Landroid/system/OsConstants;" "S_IFMT" "I"))
          (dex-sget "Landroid/system/OsConstants;" "S_IFLNK" "I"))))))
(defjava "Landroid/system/OsConstants;" "errnoName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((errno :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "E"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          errno)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/system/StructStat;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/system/StructStat.java")
(defjava-field "Landroid/system/StructStat;" "st_dev" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_ino" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_nlink" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_rdev" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_size" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_blksize" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_blocks" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_atime" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_mtime" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_ctime" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_mode" "I" :type :jint :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_uid" "I" :type :jint :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_gid" "I" :type :jint :access (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_atim" "Landroid/system/StructTimespec;" :type :jobject :access
  (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_mtim" "Landroid/system/StructTimespec;" :type :jobject :access
  (:public :final))
(defjava-field "Landroid/system/StructStat;" "st_ctim" "Landroid/system/StructTimespec;" :type :jobject :access
  (:public :final))
(defjava "Landroid/system/StructStat;" "<init>" "(JJIJIIJJJJJJJ)V" :ret :void :args
  ((st_dev :jlong)
    (st_ino :jlong)
    (st_mode :jint)
    (st_nlink :jlong)
    (st_uid :jint)
    (st_gid :jint)
    (st_rdev :jlong)
    (st_size :jlong)
    (st_atime :jlong)
    (st_mtime :jlong)
    (st_ctime :jlong)
    (st_blksize :jlong)
    (st_blocks :jlong))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/system/StructStat;" "st_dev" "J" st_dev)
    (dex-iput-wide this "Landroid/system/StructStat;" "st_ino" "J" st_ino)
    (dex-iput this "Landroid/system/StructStat;" "st_mode" "I" st_mode)
    (dex-iput-wide this "Landroid/system/StructStat;" "st_nlink" "J" st_nlink)
    (dex-iput this "Landroid/system/StructStat;" "st_uid" "I" st_uid)
    (dex-iput this "Landroid/system/StructStat;" "st_gid" "I" st_gid)
    (dex-iput-wide this "Landroid/system/StructStat;" "st_rdev" "J" st_rdev)
    (dex-iput-wide this "Landroid/system/StructStat;" "st_size" "J" st_size)
    (dex-iput-wide this "Landroid/system/StructStat;" "st_atime" "J" st_atime)
    (dex-iput-wide this "Landroid/system/StructStat;" "st_mtime" "J" st_mtime)
    (dex-iput-wide this "Landroid/system/StructStat;" "st_ctime" "J" st_ctime)
    (dex-iput-wide this "Landroid/system/StructStat;" "st_blksize" "J" st_blksize)
    (dex-iput-wide this "Landroid/system/StructStat;" "st_blocks" "J" st_blocks)
    (dex-iput-object this "Landroid/system/StructStat;" "st_atim" "Landroid/system/StructTimespec;"
      (let
        ((%new-1 (dex-new-instance "Landroid/system/StructTimespec;")))
        (dex-invoke-direct %new-1 "Landroid/system/StructTimespec;" "<init>" "(JJ)V" st_atime
          (dex-int-to-long 0))
        %new-1))
    (dex-iput-object this "Landroid/system/StructStat;" "st_mtim" "Landroid/system/StructTimespec;"
      (let
        ((%new-2 (dex-new-instance "Landroid/system/StructTimespec;")))
        (dex-invoke-direct %new-2 "Landroid/system/StructTimespec;" "<init>" "(JJ)V" st_mtime
          (dex-int-to-long 0))
        %new-2))
    (dex-iput-object this "Landroid/system/StructStat;" "st_ctim" "Landroid/system/StructTimespec;"
      (let
        ((%new-3 (dex-new-instance "Landroid/system/StructTimespec;")))
        (dex-invoke-direct %new-3 "Landroid/system/StructTimespec;" "<init>" "(JJ)V" st_ctime
          (dex-int-to-long 0))
        %new-3))))
(defjava-class "Landroid/system/StructTimespec;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/system/StructTimespec.java")
(defjava-field "Landroid/system/StructTimespec;" "tv_sec" "J" :type :jlong :access (:public :final))
(defjava-field "Landroid/system/StructTimespec;" "tv_nsec" "J" :type :jlong :access (:public :final))
(defjava "Landroid/system/StructTimespec;" "<init>" "(JJ)V" :ret :void :args
  ((tv_sec :jlong) (tv_nsec :jlong))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/system/StructTimespec;" "tv_sec" "J" tv_sec)
    (dex-iput-wide this "Landroid/system/StructTimespec;" "tv_nsec" "J" tv_nsec)))
