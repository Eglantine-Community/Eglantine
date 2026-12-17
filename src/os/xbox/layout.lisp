;;;; layout.lisp - the Xbox Series X|S's memory map in the core's flat 4 GiB.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The console gives a title a 64-bit address space; xspe's x86 guest
;;;; reads the core's flat 4 GiB (src/core/mem.lisp), so every image is
;;;; placed below 4 GiB and rebased with its base relocations (pe.lisp; an
;;;; image with none that must sit above 4 GiB is refused, by name). No
;;;; title can rely on the console's addresses: the loader and XMem give
;;;; them out.
;;;;
;;;;   00010000-00110000  the HLE thunks (params.lisp), the exit and return thunks the last two
;;;;   00400000-20000000  the images, the executable first, each 64 KiB aligned
;;;;   20000000-22000000  the threads' stacks, the main thread's at the top
;;;;   22000000-22100000  the threads' TEBs and TLS blocks (GS points at a TEB)
;;;;   22100000-22700000  the loader's data (params.lisp: +image-base+, +image-end+, +kdata-base+) (names, the TLS slot arrays)
;;;;   22700000-22800000  the HLE's objects a handle points at (task queues, async states, users)
;;;;   28000000-30000000  the XMemAlloc heap (hle/xmem.lisp), an arena of 4 KiB granules
;;;;   30000000-60000000  the physical pages' store: XMemAllocatePhysicalPages's 64 KiB pages
;;;;   60000000-80000000  lib's staging area: a file read whole (src/lib/util.lisp)
;;;;   80000000-F0000000  XMemVirtualAlloc's range in 64 KiB granules; physical pages are mapped
;;;;                      in it (XMemMapPhysicalPages: aliases of the store's pages)

(in-package :os.xbox)

(defconstant +stack-base+ #x20000000)
(defconstant +stack-end+ #x22000000)
(defconstant +teb-base+ #x22000000)
(defconstant +kdata-end+ #x22700000)
(defconstant +hobj-base+ #x22700000)
(defconstant +hobj-end+ #x22800000)
(defconstant +heap-base+ #x28000000)
(defconstant +heap-end+ #x30000000)
(defconstant +phys-base+ #x30000000)
(defconstant +phys-end+ #x60000000)
(defconstant +virt-base+ #x80000000)
(defconstant +virt-end+ #xF0000000)
