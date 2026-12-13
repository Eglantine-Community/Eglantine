# SPDX-License-Identifier: GPL-3.0-or-later
# Shared USB host controller core (src/dev/usb/core), tested standalone in every build.
set(xspe_usb_core_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/usb/core/files.cmake)
set(xspe_usb_core_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_usb_core_saved})
xspe_eval_test(dev_usb_core ${XSPE_CORE} ${XSPE_LIB} ${xspe_usb_core_files} ${CMAKE_CURRENT_LIST_DIR}/core.lisp)
