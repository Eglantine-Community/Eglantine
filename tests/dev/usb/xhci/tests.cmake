# SPDX-License-Identifier: GPL-3.0-or-later
# The xHCI controller's description (src/dev/usb/xhci), in every build: no machine
# maps one yet, so the test takes the baseline device's files and the
# controller's itself (a controller of the test's own, its time and its
# memory the test's).
set(xspe_xhci_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/usb/xhci/files.cmake)
set(xspe_xhci_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_xhci_saved})
xspe_eval_test(dev_xhci ${XSPE_CORE} ${XSPE_LIB} ${xspe_xhci_files} ${CMAKE_CURRENT_LIST_DIR}/xhci.lisp)
