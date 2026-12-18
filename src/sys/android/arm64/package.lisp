;;;; package.lisp - the SYS.ANDROID package: AArch64 EL0 board wiring composed with OS.ANDROID.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.android
  (:use :cl :core :lib :isa.a64 :os.android)
  (:export
    ;; machine state and clock (sched.lisp, loop.lisp)
    #:*cpu* #:cur-cpu #:*now* #:*insns* #:*frames* #:*cpi* #:*frame-limit* #:*insn-limit*
    #:*android-stop* #:*exit-code* #:*last-exc* #:*last-exc-pc*
    #:+cpu-hz+ #:+cpu-hz-x4+ #:+cpu-hz-a720+ #:+cpu-hz-a520+ #:+cntfrq+ #:+frame-cycles+
    #:android-clock-usec #:android-reset #:android-run #:android-boot
    ;; re-exported OS.ANDROID memory, display, SVC/bionic HLE and ELF64 loader symbols
    #:+aspace-bits+ #:+image-base+ #:+hle-thunk-base+ #:+hle-thunk-size+
    #:+tls-base+ #:+stack-top+ #:+brk-base+ #:+brk-end+ #:+malloc-base+ #:+malloc-end+
    #:+mmap-base+ #:+mmap-end+ #:+stage-base+
    #:+tls-slot-self+ #:+tls-slot-thread-id+ #:+tls-slot-errno+ #:+tls-slot-bionic-tls+
    #:+tls-slot-dtv+ #:+tls-slot-stack-guard+ #:+tls-stack-canary+
    #:android-read8 #:android-read16 #:android-read32 #:android-read64
    #:android-write8 #:android-write16 #:android-write32 #:android-write64
    #:android-peek32 #:android-brk #:android-mmap #:android-munmap
    #:android-malloc #:android-free #:*brk-cur* #:*mmap-cursor* #:*malloc-used*
    #:*fb-addr* #:*fb-w* #:*fb-h* #:*fb-stride* #:*fb-fmt* #:*fb-enabled*
    #:*present-count* #:*vbl-count* #:*hash-every*
    #:+fb-fmt-rgba8888+ #:+fb-fmt-rgb565+
    #:android-size #:android-pixel #:android-frame-hash #:android-show #:android-frame
    #:+hook-log-print+ #:+hook-log-write+ #:+hook-malloc+ #:+hook-calloc+ #:+hook-free+
    #:+hook-memcpy+ #:+hook-memmove+ #:+hook-memset+ #:+hook-strlen+ #:+hook-puts+
    #:+hook-exit+ #:+hook-errno+ #:+hook-cxa-atexit+ #:+hook-present+ #:+hook-abort+
    #:svc-reset #:bionic-thunk-addr #:bionic-lookup-name #:svc-dispatch #:bionic-dispatch
    #:*svc-calls* #:*svc-unknown-calls* #:*bionic-calls* #:*stdout-len* #:*stdout-buf*
    #:*log-len* #:*log-buf* #:*log-count* #:*cur-pid* #:*cur-tid*
    #:vfs-reset #:vfs-clear-root #:vfs-set-root-stage #:vfs-set-root-wmem #:vfs-set-root-arg
    #:*apk-mounted* #:*apk-entry-count* #:apk-reset #:apk-mount-bytes #:apk-mount-file
    #:*dex-loaded* #:*dex-class-count* #:*dex-field-count* #:*dex-method-count* #:*dex-todo-count*
    #:dex-reset #:dex-load-bytes #:dex-exec-method #:defjava-class #:defjava-field #:defjava #:defjava-todo
    #:+jni-vm-ptr+ #:+jni-env-ptr+ #:+jni-version-1-6+ #:*jni-calls* #:*jni-exception* #:jni-reset #:android-jni-call
    #:+vk-api-version-1-3+ #:+vk-success+ #:*vk-calls* #:*vk-submit-count* #:*vk-draw-count* #:*vk-shader-count*
    #:vk-reset #:android-vulkan-call
    #:+egl-true+ #:+egl-false+ #:+egl-success+ #:*gles-calls* #:*gles-draw-count* #:*gles-swap-count*
    #:gles-reset #:android-gles-call
    #:*android-entry* #:*android-load-bias* #:*android-image-kind* #:*android-jni-onload*
    #:*android-relocs-applied* #:*android-imports-bound* #:*android-sym-resolved*
    #:*android-libs-loaded* #:*android-libs-hle* #:*mod-count* #:*exp-count* #:*init-fn-count*
    #:loader-reset #:android-load-bytes #:android-load-file))
