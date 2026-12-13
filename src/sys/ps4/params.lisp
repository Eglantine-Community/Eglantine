;;;; params.lisp - the PS4's build-time parameters of the Orbis family's shared area.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; src/os/orbis is shared by the PS4 and the PS5; what differs between
;;;; them is a constant here (docs/design.md, "Zero cost"), never a run-time
;;;; test: the SELF header's magic and version, and where the loader and the
;;;; kernel put things in the guest's address space.
;;;;
;;;; The address space is the core's flat 4 GiB (src/core/mem.lisp): every
;;;; guest address the HLE hands out is below 2^32, so the x86-64 code's
;;;; 64-bit pointers have zero upper halves. The layout:
;;;;
;;;;   #x00010000  HLE thunks: an import bound to an HLE function points here
;;;;   #x00400000  modules: eboot.bin, then each PRX, page aligned
;;;;   #x0C000000  thread stacks (the main thread's 8 MiB, then 1 MiB each)
;;;;   #x10000000  thread control blocks and static TLS (64 KiB each)
;;;;   #x10400000  the kernel's own data (module names, HLE variables, threads)
;;;;   #x10800000  the kernel's memory, first part: the C heap, flexible memory,
;;;;               small direct memory
;;;;   #x60000000  lib's staging area (files read whole, src/lib/util.lisp):
;;;;               32 MiB of it (the largest file it holds)
;;;;   #x62000000  the kernel's memory, second part: direct memory of 256 MiB
;;;;               and more (a Unity game maps 2 GiB at once)
;;;;
;;;; Sources: the SELF header's layout and the PS4 ELF extensions as
;;;; shadPS4's src/core/loader/elf.h describes them [SHADPS4] (a reference
;;;; for facts, no code taken).

(in-package :os.orbis)

;; the SELF headers this machine loads: their first words read big-endian (a
;; list, fixed at build time: the PS4 has one, 4F 15 3D 1D; self.lisp's
;; self-magic-p tests each), and the version byte that follows (PS4 SELFs: 0)
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *self-magics* '(#x4F153D1D)))
(defconstant +self-version+ 0)

;; the address layout above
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
(defconstant +kmem2-base+ #x62000000)
(defconstant +kmem2-end+ #xFFFF0000)
(defconstant +stage-limit+ #x02000000)

;; the direct memory the kernel reports (sceKernelGetDirectMemorySize): the
;; console's 5 GiB do not fit the flat space; the second part of the
;; kernel's range
(defconstant +direct-memory-size+ (- +kmem2-end+ +kmem2-base+))
