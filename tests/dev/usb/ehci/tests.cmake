# SPDX-License-Identifier: GPL-3.0-or-later
# The EHCI controller's description (src/dev/usb/ehci), in every build: no machine
# maps one yet, so the test takes the baseline device's files and the
# controller's itself (a controller of the test's own, its time and its
# memory the test's).
set(xspe_ehci_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/usb/ehci/files.cmake)
set(xspe_ehci_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_ehci_saved})
xspe_eval_test(dev_ehci ${XSPE_CORE} ${XSPE_LIB} ${xspe_ehci_files} ${CMAKE_CURRENT_LIST_DIR}/ehci.lisp)
