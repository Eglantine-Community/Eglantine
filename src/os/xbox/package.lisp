;;;; package.lisp - the OS.XBOX package: what the Xbox Series X|S and the Xbox One share.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A GDK title is an x86-64 PE32+ executable that imports the console's
;;;; DLLs (src/os/xbox/README.md). The CPU and the PE32+ loader are the
;;;; shared x86-64 area's (SYS.X64); this package has the memory map
;;;; (layout.lisp), the start of the title (boot.lisp), and, in the HLE
;;;; area src/os/xbox/hle, the console DLLs' functions. A machine's
;;;; differences are its profile (XSPE_XBOX_PROFILE), loaded after this file.

(defpackage :os.xbox
  (:use :cl :core :lib :isa.x86 :sys.x64 :sched)
  (:export
    ;; the build-time profile (profile.lisp; the machine's, XSPE_XBOX_PROFILE)
    #:*xbox-form-name* #:*xbox-tag* #:+xbox-device-type+ #:+xbox-gpu-optimal+ #:+xbox-standard+ #:+xbox-esram-size+
    ;; the memory map (layout.lisp)
    #:+stack-base+ #:+stack-end+ #:+teb-base+ #:+kdata-end+ #:+hobj-base+ #:+hobj-end+
    #:+heap-base+ #:+heap-end+ #:+virt-base+ #:+virt-end+ #:+phys-base+ #:+phys-end+
    ;; the start (boot.lisp); the loader is the shared x86-64 area's (src/sys/x64/pe.lisp)
    #:xbox-say #:xbox-load-title #:xbox-start #:xbox-run
    ;; the title's files (hle/xfile.lisp): the drive G: over the title's folder, the file side of CloseHandle
    #:xfile-mount #:xfile-close-handle))
