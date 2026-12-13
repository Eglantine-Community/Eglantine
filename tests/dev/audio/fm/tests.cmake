# SPDX-License-Identifier: GPL-3.0-or-later
# Shared Yamaha FM synthesis core (src/dev/audio/fm), tested standalone in every build.
set(xspe_fm_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/fm/files.cmake)
set(xspe_fm_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_fm_saved})
xspe_eval_test(dev_fm ${XSPE_CORE} ${xspe_fm_files} ${CMAKE_CURRENT_LIST_DIR}/fm.lisp)
