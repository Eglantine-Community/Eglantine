# SPDX-License-Identifier: GPL-3.0-or-later
# The Windows process (the machine win32, after the virtual DLLs of src/sys/win32): the memory map,
# the DLL manager, the process's blocks and its start, then the dispatch made from every DLL's
# forms. An HLE area (XSPE_MACHINE_HLE_AREAS).
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/layout.lisp
    ${CMAKE_CURRENT_LIST_DIR}/object.lisp
    ${CMAKE_CURRENT_LIST_DIR}/thread.lisp
    ${CMAKE_CURRENT_LIST_DIR}/context.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vm.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sync.lisp
    ${CMAKE_CURRENT_LIST_DIR}/file.lisp
    ${CMAKE_CURRENT_LIST_DIR}/reg.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sysinfo.lisp
    ${CMAKE_CURRENT_LIST_DIR}/dlls.lisp
    ${CMAKE_CURRENT_LIST_DIR}/process.lisp
    ${CMAKE_CURRENT_LIST_DIR}/dispatch.lisp
    ${CMAKE_CURRENT_LIST_DIR}/syscall.lisp
    ${CMAKE_CURRENT_LIST_DIR}/start.lisp)
