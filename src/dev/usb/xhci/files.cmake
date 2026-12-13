# SPDX-License-Identifier: GPL-3.0-or-later
# An xHCI USB host controller (xhci.lisp): its registers, root hub ports,
# command ring, event ring and interrupter, with no device on its ports, on
# the baseline device (src/dev/dev). No machine maps one yet: its tests
# (tests/dev/usb/xhci) load it themselves.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xhci.lisp)
