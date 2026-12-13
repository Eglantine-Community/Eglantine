;;;; package.lisp - the OS.ORBIS package: what the PS4 and the PS5 share.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The Orbis OS family (src/os/orbis/README.md): SELF and ELF loading with
;;;; the PS4/PS5 extensions, PRX modules and NIDs, and the kernel HLE both
;;;; machines have. A machine's differences are its params.lisp
;;;; (XSPE_ORBIS_PARAMS), loaded after this file.

(defpackage :os.orbis
  (:use :cl :core :lib :isa.x86 :sys.x64)
  ;; the shared x86-64 area's (src/sys/x64): the thunks' range the params define, the CPU; exported again
  (:import-from :sys.x64 #:+thunk-base+ #:+thunk-size+ #:*x64-abi* #:*cpu* #:*cpu-insns* #:*cpu-stopped*
                #:*exit-code* #:*cpu-nested* #:*cpu-rip-set* #:gpr #:xmm #:cpu-push #:cpu-pop #:cpu-run #:cpu-clear
                #:guest-call #:say-trail #:say-stop #:thunk-call #:+cpu-go+ #:+cpu-returned+ #:+cpu-stop+
                #:+return-thunk+)
  (:export
    ;; the machine's parameters (params.lisp)
    #:*self-magics* #:self-magic-p #:+self-version+ #:+thunk-base+ #:+thunk-size+ #:+module-base+ #:+module-end+
    #:+kdata-base+ #:+kdata-end+ #:+kmem-base+ #:+kmem-end+ #:+kmem2-base+ #:+kmem2-end+ #:+stage-limit+ #:+stack-base+ #:+stack-end+ #:+tcb-base+ #:+tcb-end+
    #:+direct-memory-size+
    ;; NIDs (nid.lisp)
    #:orbis-nid #:lib-hash #:compute-orbis-nid #:compute-lib-hash #:nid-string #:nid-decode #:id-decode #:name-hash
    ;; SELF and ELF (self.lisp), modules (module.lisp), linking (link.lisp), boot (boot.lisp)
    #:orbis-image #:module-load #:module-reset #:*mod-count* #:*mod-base* #:*mod-end* #:*mod-entry*
    #:*mod-init* #:*mod-name* #:*mod-namelen* #:*mod-procparam* #:*mod-tls-image* #:*mod-tls-filesz*
    #:*mod-tls-memsz* #:*mod-tls-align* #:*mod-tls-modid* #:*mod-tls-offset* #:*mod-started* #:*mod-type*
    #:*mod-init-array* #:*mod-init-arraysz* #:*mod-preinit-array* #:*mod-preinit-arraysz*
    #:link-all #:link-module #:export-find #:hle-resolve #:+unk-thunks+ #:+unk-max+ #:*unk-count* #:*unk-nid* #:*unk-lib*
    #:*unk-name* #:*unk-calls* #:*unk-module* #:*tls-static-size* #:*tls-static-align*
    #:*link-lle* #:*link-hle* #:*link-unknown* #:*exp-count*
    #:orbis-load-game #:*game-dir* #:*game-dir-len* #:module-say
    ;; the HLE (hle.lisp), the CPU (cpu.lisp), the start (boot.lisp)
    #:defhle #:defhle-todo #:hle-arg #:define-orbis-dispatch #:*hle-log* #:*hle-todo-calls* #:*hle-unknown-calls*
    #:*cpu* #:*cpu-insns* #:*cpu-stopped* #:*exit-code* #:cpu-run #:cpu-reset #:guest-call #:cpu-push #:cpu-pop
    #:*cpu-nested* #:xmm #:cpu-clear
    #:+cpu-go+ #:+cpu-returned+ #:+cpu-stop+ #:orbis-start #:gpr #:say-trail #:hle-tick #:*cpu-rip-set*
    #:thread-say-all #:sched-timer-next #:sched-timer-due #:stack-arg
    ;; the display (display.lisp): scan-out buffers, flips, vblanks; DISPLAY-SHOW is the machine's
    #:display-register #:display-flip #:display-show #:display-tick #:display-queue-flip #:display-vblank-due
    #:+display-labels+ #:+display-buffers+ #:+dsp-refresh-insns+ #:*dsp-flips* #:*dsp-shown* #:*dsp-current*
    #:*dsp-vblanks* #:*dsp-flip-arg* #:*dsp-next-vblank* #:*dsp-q-count* #:*dsp-rate* #:*dsp-address*
    #:*dsp-format* #:*dsp-tiling* #:*dsp-width* #:*dsp-height* #:*dsp-pitch*))

(in-package :os.orbis)

;; the guest's calling convention for the shared x86-64 area (src/sys/x64): System V AMD64 [X86PSABI]
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *x64-abi* :sysv-x86-64 "the guest's calling convention, a constant of the build"))
