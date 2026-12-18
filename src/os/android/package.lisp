;;;; package.lisp - the OS.ANDROID package: ISA-parametric Android OS/HLE layer
;;;; (bionic TLS, wide memory allocators, display scan-out, Linux syscall/bionic HLE, ELF64 loader).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :os.android
  (:use :cl :core :lib)
  (:export
    ;; shared OS run state (mem.lisp)
    #:*frames* #:*android-stop* #:*frame-done* #:*exit-code*
    ;; 64-bit guest memory, bionic TLS, brk/mmap/malloc (mem.lisp)
    #:+aspace-bits+ #:+image-base+ #:+hle-thunk-base+ #:+hle-thunk-size+ #:+init-trampoline+
    #:+jni-base+ #:+jni-vm-ptr+ #:+jni-vm-vtable+ #:+jni-env-ptr+ #:+jni-env-vtable+ #:+jni-thunk-base+
    #:+vk-thunk-base+ #:+gles-thunk-base+ #:+gles-str-base+
    #:+tls-base+ #:+stack-top+ #:+lib-base+ #:+lib-end+
    #:+brk-base+ #:+brk-end+ #:+malloc-base+ #:+malloc-end+
    #:+mmap-base+ #:+mmap-end+ #:+vfs-path-stage+ #:+vfs-io-stage+ #:+stage-base+ #:+lib-stage-base+
    #:+apk-raw-base+ #:+apk-raw-max+ #:+apk-pool-base+ #:+apk-pool-end+
    #:+tls-slot-self+ #:+tls-slot-thread-id+ #:+tls-slot-errno+ #:+tls-slot-bionic-tls+
    #:+tls-slot-dtv+ #:+tls-slot-stack-guard+ #:+tls-errno-off+ #:+tls-stack-canary+
    #:init-bionic-tls #:mem-reset
    #:android-read8 #:android-read16 #:android-read32 #:android-read64
    #:android-write8 #:android-write16 #:android-write32 #:android-write64
    #:android-peek32 #:android-brk #:android-mmap #:android-munmap
    #:android-malloc #:android-free #:*brk-cur* #:*mmap-cursor* #:*malloc-used*
    ;; display surface and picture (present.lisp)
    #:*fb-addr* #:*fb-w* #:*fb-h* #:*fb-stride* #:*fb-fmt* #:*fb-enabled*
    #:*present-count* #:*vbl-count* #:*hash-every*
    #:+fb-fmt-rgba8888+ #:+fb-fmt-rgb565+
    #:display-reset #:android-size #:android-pixel #:android-frame-hash #:android-show #:android-frame
    ;; APK/ZIP archive reader (apk.lisp)
    #:*apk-mounted* #:*apk-entry-count* #:*apk-data-ea* #:*apk-data-size*
    #:apk-reset #:apk-mount-bytes #:apk-mount-file
    #:apk-find-entry-stage #:apk-find-entry-wmem #:apk-find-lib-wmem #:apk-find-main-lib
    ;; guest VFS (vfs.lisp)
    #:+at-fdcwd+ #:+o-rdonly+ #:+o-wronly+ #:+o-rdwr+ #:+o-creat+ #:+o-trunc+ #:+o-append+
    #:+seek-set+ #:+seek-cur+ #:+seek-end+
    #:+neg-enoent+ #:+neg-ebadf+ #:+neg-eacces+ #:+neg-einval+ #:+neg-emfile+
    #:vfs-reset #:vfs-clear-root #:vfs-set-root-stage #:vfs-set-root-wmem #:vfs-set-root-arg
    #:vfs-set-elf-dir-from-stage #:vfs-openat #:vfs-close #:vfs-lseek #:vfs-read #:vfs-write
    #:vfs-pread #:vfs-pwrite #:vfs-fstat #:vfs-newfstatat #:vfs-open-lib
    ;; Linux asm-generic syscall & bionic HLE core + ISA hooks (svc.lisp)
    #:+hook-log-print+ #:+hook-log-write+ #:+hook-malloc+ #:+hook-calloc+ #:+hook-free+
    #:+hook-memcpy+ #:+hook-memmove+ #:+hook-memset+ #:+hook-strlen+ #:+hook-puts+
    #:+hook-exit+ #:+hook-errno+ #:+hook-cxa-atexit+ #:+hook-present+ #:+hook-abort+
    #:+hook-dlopen+ #:+hook-dlsym+ #:+hook-dlclose+
    #:+hook-unknown+ #:+max-bionic-hooks+
    #:write-cstr-literal #:android-clock-usec #:android-sleep-cycles #:android-write-uname-machine #:bionic-install-thunks
    #:svc-reset #:bionic-thunk-addr #:bionic-lookup-name
    #:android-linux-syscall #:android-bionic-call
    #:*svc-calls* #:*svc-unknown-calls* #:*bionic-calls* #:*stdout-len* #:*stdout-buf*
    #:*log-len* #:*log-buf* #:*log-count* #:*cur-pid* #:*cur-tid*
    ;; DEX 035..040 loader, bytecode executor & defjava-* class registry (dex.lisp)
    #:*dex-loaded* #:*dex-class-count* #:*dex-field-count* #:*dex-method-count* #:*dex-todo-count*
    #:dex-reset #:dex-register-class-hash #:dex-register-method-hash
    #:dex-find-class-hash #:dex-find-class-wmem #:dex-find-method-hash #:dex-find-method-wmem
    #:dex-load-bytes #:dex-exec-method
    #:defjava-class #:defjava-field #:defjava #:defjava-todo
    ;; JNI JavaVM / JNIEnv vtables & HLE dispatch (jni.lisp)
    #:+jni-version-1-6+ #:+jni-ok+ #:+jni-hook-base+ #:+jni-hook-count+
    #:+jni-get-env+ #:+jni-get-version+ #:+jni-find-class+
    #:+jni-get-method-id+ #:+jni-call-int-method+ #:+jni-get-static-mid+ #:+jni-call-static-int+
    #:+jni-new-string-utf+ #:+jni-get-string-len+ #:+jni-get-string-chars+ #:+jni-rel-string-chars+
    #:+jni-get-array-len+ #:+jni-new-int-array+ #:+jni-get-int-region+ #:+jni-set-int-region+
    #:+jni-exception-check+ #:+jni-exception-clear+ #:+jni-delete-local-ref+
    #:*jni-exception* #:*jni-calls*
    #:jni-thunk-addr #:jni-reset #:android-jni-call
    ;; Guest Vulkan 1.3 HLE forwarding (vulkan.lisp)
    #:+vk-api-version-1-3+ #:+vk-success+ #:+vk-hook-base+ #:+vk-thunk-count+
    #:*vk-calls* #:*vk-submit-count* #:*vk-draw-count* #:*vk-shader-count*
    #:vk-thunk-addr #:vk-lookup-name #:vk-reset #:android-vulkan-call
    ;; Guest EGL 1.5 / GLES 3.2 HLE forwarding (gles.lisp)
    #:+gles-hook-base+ #:+gles-thunk-count+ #:+egl-true+ #:+egl-false+ #:+egl-success+
    #:*gles-calls* #:*gles-draw-count* #:*gles-swap-count*
    #:gles-thunk-addr #:gles-lookup-name #:gles-reset #:android-gles-call
    ;; ELF64 / ET_DYN multi-library loader (loader.lisp)
    #:*android-elf-machine* #:*android-reloc-relative* #:*android-reloc-abs64*
    #:*android-reloc-glob-dat* #:*android-reloc-jump-slot*
    #:*android-entry* #:*android-load-bias* #:*android-image-kind* #:*android-jni-onload*
    #:*android-relocs-applied* #:*android-imports-bound* #:*android-sym-resolved*
    #:*android-libs-loaded* #:*android-libs-hle* #:*mod-count* #:*exp-count*
    #:*init-fn-count* #:*init-fns*
    #:loader-reset #:lookup-export-symbol #:android-load-bytes #:android-load-file))
