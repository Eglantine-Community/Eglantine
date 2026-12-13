# SPDX-License-Identifier: GPL-3.0-or-later
# Yamaha YM2203 OPN FM + SSG + Timer A/B (src/dev/audio/ym2203) unit test.
set(xspe_ym2203_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/ym2203/files.cmake)
set(xspe_ym2203_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_ym2203_saved})
xspe_eval_test(dev_ym2203 ${XSPE_CORE} ${xspe_ym2203_files} ${CMAKE_CURRENT_LIST_DIR}/ym2203.lisp)
