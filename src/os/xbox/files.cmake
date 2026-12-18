# SPDX-License-Identifier: GPL-3.0-or-later
# The Xbox OS family (the Xbox Series X|S and the Xbox One), in load order: what both
# machines share. The shared x86-64 area's package and the machine's parameters
# (XSPE_X64_PARAMS) come first, then this package, the machine's profile
# (XSPE_XBOX_PROFILE), the memory map, the x86-64 CPU and the PE32+ loader, and the
# start of a title. The console DLLs' HLE is an area of its own (hle/files.cmake).
# the thread machinery (src/core/sched) first: the guest threads are its slots (thread.lisp)
include(${CMAKE_CURRENT_LIST_DIR}/../../core/sched/files.cmake)
if(NOT XSPE_X64_PARAMS)
    message(FATAL_ERROR "src/os/xbox: the machine sets no XSPE_X64_PARAMS")
endif()
if(NOT XSPE_XBOX_PROFILE)
    message(FATAL_ERROR "src/os/xbox: the machine sets no XSPE_XBOX_PROFILE")
endif()
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/../../sys/x64/package.lisp
    ${XSPE_X64_PARAMS}
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${XSPE_XBOX_PROFILE}
    ${CMAKE_CURRENT_LIST_DIR}/layout.lisp
    ${CMAKE_CURRENT_LIST_DIR}/../../sys/x64/cpu.lisp
    ${CMAKE_CURRENT_LIST_DIR}/../../sys/x64/pe.lisp
    ${CMAKE_CURRENT_LIST_DIR}/boot.lisp
    ${CMAKE_CURRENT_LIST_DIR}/handle.lisp
    ${CMAKE_CURRENT_LIST_DIR}/thread.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sync.lisp)
