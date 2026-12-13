# SPDX-License-Identifier: GPL-3.0-or-later
# Apple iOS AArch64 EL0 board wiring (src/sys/ios/README.md), loaded after the shared
# Darwin/XNU OS/HLE layer (src/os/darwin via XSPE_MACHINE_OS):
# board package (package.lisp), 24 MHz counter & CPU state (sched.lisp),
# AArch64 Darwin ABI & stub adapters (abi.lisp), and EL0 exception/frame run loop (loop.lisp).
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sched.lisp
    ${CMAKE_CURRENT_LIST_DIR}/abi.lisp
    ${CMAKE_CURRENT_LIST_DIR}/loop.lisp)
