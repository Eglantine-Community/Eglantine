# SPDX-License-Identifier: GPL-3.0-or-later
# Android arm64 board wiring around AArch64 EL0 (src/sys/android/arm64/README.md),
# loaded after the shared Android OS/HLE layer (src/os/android via XSPE_MACHINE_OS):
# board package (package.lisp), AArch64 clocks and CPU state (sched.lisp),
# AArch64 SVC/bionic ABI adapters (abi.lisp), and reset / boot / run loop (loop.lisp).
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sched.lisp
    ${CMAKE_CURRENT_LIST_DIR}/abi.lisp
    ${CMAKE_CURRENT_LIST_DIR}/loop.lisp)
