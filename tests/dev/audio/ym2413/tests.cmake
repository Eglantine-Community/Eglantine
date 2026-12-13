# SPDX-License-Identifier: GPL-3.0-or-later
# Yamaha YM2413 OPLL FM synthesizer (src/dev/audio/ym2413), tested standalone in every build.
set(xspe_ym2413_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/ym2413/files.cmake)
set(xspe_ym2413_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_ym2413_saved})
xspe_eval_test(dev_ym2413 ${XSPE_CORE} ${xspe_ym2413_files} ${CMAKE_CURRENT_LIST_DIR}/ym2413.lisp)
