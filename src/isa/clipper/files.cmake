# SPDX-License-Identifier: GPL-3.0-or-later
# The CLIPPER C100/C300 (src/isa/clipper/README.md, package ISA.CLIPPER).
list(APPEND XSPE_LISP ${CMAKE_CURRENT_LIST_DIR}/package.lisp ${CMAKE_CURRENT_LIST_DIR}/state.lisp
    ${CMAKE_CURRENT_LIST_DIR}/ops.lisp ${CMAKE_CURRENT_LIST_DIR}/sem.lisp ${CMAKE_CURRENT_LIST_DIR}/exec.lisp
    ${CMAKE_CURRENT_LIST_DIR}/asm.lisp)
