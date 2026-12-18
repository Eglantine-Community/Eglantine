;;;; package.lisp - the OS.WIN32 package: the Windows DLLs as virtual shared libraries.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The DLLs a Windows x64 program imports (kernel32.dll, ntdll.dll, user32.dll, ...), each one a
;;;; virtual shared library: no file on disk, the DLL manager presents it as if it were at its
;;;; canonical place (C:\Windows\System32\<name>), its exports hooks of the shared grammar
;;;; (src/core/hook.lisp) that an import binds to, as NVN's procedures are (src/os/horizon/nn).
;;;; README.md says what is here; win32.lisp has the forms. A body runs on the shared x86-64 area's
;;;; CPU (SYS.X64: its registers, guest calls); the machine win32 (machine.cmake) adds the process
;;;; (nt/: the memory map, the DLL manager, the PEB and the TEBs, the start) in this package.

(defpackage :os.win32
  (:use :cl :core :lib :isa.x86 :sys.x64)
  (:export
    #:defwin32-dll #:defwin32-stdcall #:defwin32-cdecl #:defwin32-thiscall #:defwin32-fastcall
    #:defwin32-stub #:defwin32-unix #:defwin32-extern #:defwin32-variable #:defwin32-equate #:defwin32-apiset #:defwin32-type #:*win32-types*
    #:*win32-dlls* #:*win32-exports* #:*win32-apisets* #:win32-dll-exports #:win32-find-export
    #:win32-apiset-host))
