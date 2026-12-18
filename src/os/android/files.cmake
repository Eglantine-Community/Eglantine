# SPDX-License-Identifier: GPL-3.0-or-later
# Android ISA-parametric OS/HLE layer (src/os/android/README.md):
# package (package.lisp), 39-bit wide address space with bionic TLS and brk/mmap/malloc
# allocators (mem.lisp), display surface scan-out and hashing (present.lisp), Linux
# asm-generic syscall and bionic HLE core (svc.lisp), and ELF64 / ET_DYN dynamic loader
# (loader.lisp).
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/mem.lisp
    ${CMAKE_CURRENT_LIST_DIR}/present.lisp
    ${CMAKE_CURRENT_LIST_DIR}/apk.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vfs.lisp
    ${CMAKE_CURRENT_LIST_DIR}/svc.lisp
    ${CMAKE_CURRENT_LIST_DIR}/dex.lisp
    ${CMAKE_CURRENT_LIST_DIR}/jni.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vulkan.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gles.lisp
    ${CMAKE_CURRENT_LIST_DIR}/loader.lisp)
