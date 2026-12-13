# SPDX-License-Identifier: GPL-3.0-or-later
# Yamaha YM2610 OPNB (src/dev/audio/ym2610), tested standalone in every build.
set(xspe_ym2610_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/ay8910/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/ym2610/files.cmake)
set(xspe_ym2610_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_ym2610_saved})
xspe_eval_test(dev_ym2610 ${XSPE_CORE} ${xspe_ym2610_files} ${CMAKE_CURRENT_LIST_DIR}/ym2610.lisp)
