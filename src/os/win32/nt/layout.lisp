;;;; layout.lisp - the Windows process's memory map in the core's flat 4 GiB.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A Windows x64 process has a 64-bit address space; xspe's x86 guest reads
;;;; the core's flat 4 GiB (src/core/mem.lisp), so every image is placed
;;;; below 4 GiB and rebased with its base relocations (src/sys/x64/pe.lisp).
;;;;
;;;;   00010000-00210000  the thunks (params.lisp): the virtual DLLs' functions, the unknown imports; at its top
;;;;                      the unix-call, syscall, exit and return thunks (nt/syscall.lisp, src/sys/x64/cpu.lisp)
;;;;   00400000-40000000  the images, the executable first, each 64 KiB aligned
;;;;   40000000-44000000  the threads' stacks, the main thread's at the top
;;;;   44000000-44400000  the threads' blocks, 64 KiB each: the TEB (8 KiB), the TLS slot array, the TLS blocks
;;;;   44400000-44410000  the PEB (4 KiB), the process parameters (4 KiB), then their strings
;;;;   48000000-48100000  the loader's names (+kdata-base+, params.lisp), 256 bytes a module
;;;;   48100000-48200000  the DLL manager's buffers (file names, paths)
;;;;   48200000-48300000  the API-set map (start B: the .apiset section of apisetschema.dll, start.lisp)
;;;;   60000000-80000000  lib's staging area: a file read whole (src/lib/util.lisp), made empty again after
;;;;                      each image is mapped
;;;;   7FFE0000-7FFE2000  KUSER_SHARED_DATA, read only, and the page after it, inside the staging area's top
;;;;                      (no image is near 512 MiB)
;;;;
;;;; The PEB's, the TEB's and the process parameters' offsets are the x64 ones of Wine's
;;;; include/winternl.h ([WINESRC], facts; each field's offset is in its comments there).

(in-package :os.win32)

(defconstant +stack-base+ #x40000000)
(defconstant +stack-end+ #x44000000)
(defconstant +teb-base+ #x44000000)
(defconstant +teb-block+ #x10000)           ; a thread's block
(defconstant +teb-size+ #x2000)
(defconstant +tls-slots+ #x2000)            ; the slot array's offset in the block (8 bytes an index)
(defconstant +tls-blocks+ #x3000)           ; the TLS blocks' offset in the block
(defconstant +peb-base+ #x44400000)
(defconstant +params-base+ #x44401000)
(defconstant +pstr-base+ #x44402000)        ; the parameters' strings
(defconstant +pstr-end+ #x44410000)
(defconstant +buf-base+ #x48100000)
(defconstant +kuser-base+ #x7FFE0000)
(defconstant +main-stack-size+ #x800000)
(defconstant +syscall-thunk+ (- +exit-thunk+ 16) "the thunk KUSER_SHARED_DATA+1000h names (syscall.lisp)")
(defconstant +unixcall-thunk+ (- +exit-thunk+ 32) "the thunk __wine_unix_call_dispatcher names (syscall.lisp)")
(defconstant +apiset-base+ #x48200000)
(defconstant +apiset-max+ #x100000)
