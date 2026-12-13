# SPDX-License-Identifier: GPL-3.0-or-later
# The Orbis OS family (the PS4 and the PS5), in load order: what both
# machines share. The machine's parameters (XSPE_ORBIS_PARAMS, its
# machine.cmake) come right after the package; they are also the shared
# x86-64 area's (src/sys/x64: its package before this one's, its CPU right
# after the parameters, the System V ABI).
if(NOT XSPE_ORBIS_PARAMS)
    message(FATAL_ERROR "src/os/orbis: the machine sets no XSPE_ORBIS_PARAMS")
endif()
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/../../sys/x64/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${XSPE_ORBIS_PARAMS}
    ${CMAKE_CURRENT_LIST_DIR}/../../sys/x64/cpu.lisp
    ${CMAKE_CURRENT_LIST_DIR}/nid.lisp
    ${CMAKE_CURRENT_LIST_DIR}/self.lisp
    ${CMAKE_CURRENT_LIST_DIR}/module.lisp
    ${CMAKE_CURRENT_LIST_DIR}/link.lisp
    ${CMAKE_CURRENT_LIST_DIR}/cpu.lisp
    ${CMAKE_CURRENT_LIST_DIR}/display.lisp
    ${CMAKE_CURRENT_LIST_DIR}/boot.lisp)
