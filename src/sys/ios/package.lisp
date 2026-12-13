;;;; package.lisp - the SYS.IOS package: AArch64 EL0 board wiring composed with OS.DARWIN.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.ios
  (:use :cl :core :lib :isa.a64 :os.darwin)
  (:export
    ;; CPU, clock & board loop (sched.lisp, loop.lisp)
    #:*cpu* #:*now* #:*insns* #:*frames* #:*frame-limit* #:*insn-limit* #:*ios-stop* #:*exit-code*
    #:+cpu-hz+ #:+page-size+ #:+aspace-bits+ #:+aspace-mask+ #:+screen-w+ #:+screen-h+
    #:+default-image-base+ #:+stub-base+ #:+exit-thunk+ #:+tls-base+ #:+fb-base+
    #:+heap-base+ #:+mmap-base+ #:+stack-top+ #:+console-mem+
    #:ios-r8 #:ios-r16 #:ios-r32 #:ios-r64 #:ios-w8 #:ios-w16 #:ios-w32 #:ios-w64
    #:ios-peek32 #:ios-clock-usec #:ios-reset #:ios-boot #:ios-run #:ios-run-frame
    ;; picture (os.darwin present.lisp, board show.lisp)
    #:ios-size #:screen-pixel #:ios-frame-hash #:ios-show #:ios-frame #:*hash-every*
    ;; Darwin/XNU syscalls, Mach traps, TLS & libSystem HLE (os.darwin darwin.lisp, board abi.lisp)
    #:+mach-reply-port+ #:+mach-thread-self+ #:+mach-task-self+ #:+mach-host-self+
    #:+stub-unresolved+ #:+stub-puts+ #:+stub-write+ #:+stub-malloc+ #:+stub-calloc+
    #:+stub-free+ #:+stub-memcpy+ #:+stub-memset+ #:+stub-exit+ #:+stub-mach-abstime+
    #:+stub-getpid+ #:+stub-pthread-self+
    #:*ios-pid* #:*bsd-calls* #:*mach-calls* #:*libsys-calls* #:*unhandled-syscalls*
    #:*bsdthread-registered* #:*heap-ptr* #:*mmap-ptr* #:*mmap-count* #:*free-count*
    #:*console-buf* #:*console-len*
    #:ios-stub-addr #:ios-tls-init #:ios-install-stubs #:ios-flush-console
    #:darwin-syscall #:libsystem-call
    ;; Mach-O 64-bit loader (os.darwin loader.lisp)
    #:*ios-entry* #:*ios-sp* #:*ios-text-base* #:*ios-image-kind*
    #:*ios-segments* #:*ios-nsyms* #:*ios-rebases* #:*ios-binds*
    #:ios-load-bytes #:ios-load-file))
