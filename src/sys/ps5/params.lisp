;;;; params.lisp - the PS5's build-time parameters of the Orbis family's shared area.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; src/os/orbis is shared by the PS4 and the PS5; what differs is a
;;;; constant of the machine's params.lisp (XSPE_ORBIS_PARAMS), never a
;;;; run-time test (docs/design.md, "Zero cost"). The names are those of
;;;; src/sys/ps4/params.lisp.
;;;;
;;;; The SELF magics: the PS5 loads SELFs with either of two, read as the
;;;; first word big-endian (as the PS4's): #x5414F5EE (bytes 54 14 F5 EE)
;;;; and the PS4's #x4F153D1D (bytes 4F 15 3D 1D: PS4 executables, which
;;;; the PS5 runs, and fake-signed ones). [ANYPS5] tools/unwrap_self.py
;;;; accepts both (SELF_MAGIC_KERNEL = 0xEEF51454 and SELF_MAGIC
;;;; = 0x1D3D154F, little-endian) and reads the header and segment records
;;;; that follow alike. *SELF-MAGICS* lists them, a build-time list that
;;;; src/os/orbis/self.lisp's SELF-MAGIC-P expands into one comparison
;;;; each. The version byte after the magic: 0, as the PS4's, unverified.
;;;;
;;;; The address layout is the PS4's in the core's flat 4 GiB
;;;; (src/core/mem.lisp; src/sys/ps4/params.lisp has the map): the
;;;; console's own layout differs, but nothing a program can rely on does,
;;;; and the shared kernel HLE hands out memory from the same two ranges.
;;;; The direct memory the kernel reports is the second range's size, as
;;;; on the PS4 (the console's 16 GiB do not fit the flat space). One
;;;; difference: the staging area's part for files read whole is 128 MiB,
;;;; not 32 (a PS5 game's eboot.bin can be near 40 MB, a Unity game's
;;;; Il2CppUserAssemblies.prx near 124 MB), so the second range starts at
;;;; #x68000000.

(in-package :os.orbis)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *self-magics* '(#x5414F5EE #x4F153D1D)
    "the SELF magics the PS5 loads, as the first word read big-endian"))
(defconstant +self-version+ 0)

;; the address layout above (src/sys/ps4/params.lisp's, the staging part 128 MiB)
(defconstant +thunk-base+ #x00010000)
(defconstant +thunk-size+ #x00100000)
(defconstant +module-base+ #x00400000)
(defconstant +module-end+ #x0C000000)
(defconstant +stack-base+ #x0C000000)
(defconstant +stack-end+ #x10000000)
(defconstant +tcb-base+ #x10000000)
(defconstant +tcb-end+ #x10400000)
(defconstant +kdata-base+ #x10400000)
(defconstant +kdata-end+ #x10800000)
(defconstant +kmem-base+ #x10800000)
(defconstant +kmem-end+ #x60000000)
(defconstant +kmem2-base+ #x68000000)
(defconstant +kmem2-end+ #xFFFF0000)
(defconstant +stage-limit+ #x08000000)

(defconstant +direct-memory-size+ (- +kmem2-end+ +kmem2-base+))
