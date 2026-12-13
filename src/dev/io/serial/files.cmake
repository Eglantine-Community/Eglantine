# SPDX-License-Identifier: GPL-3.0-or-later
# A serial line between a UART and the device on its port: a byte stream
# each way with RTS/CTS flow control and the modem lines, and the debug
# console, the simplest device (serial.lisp). On the baseline device
# (src/dev/dev).
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/serial.lisp)
