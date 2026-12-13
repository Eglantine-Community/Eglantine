# SPDX-License-Identifier: GPL-3.0-or-later
# Namco 3-voice 4-bit wavetable sound generator (src/dev/audio/namcowsg) unit test.
set(xspe_namcowsg_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/namcowsg/files.cmake)
set(xspe_namcowsg_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_namcowsg_saved})
xspe_eval_test(dev_namcowsg ${XSPE_CORE} ${xspe_namcowsg_files} ${CMAKE_CURRENT_LIST_DIR}/namcowsg.lisp)
