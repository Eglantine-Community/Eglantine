# SPDX-License-Identifier: GPL-3.0-or-later
# MOS 6581/8580 SID 3-voice synth (src/dev/audio/sid) unit test.
set(xspe_sid_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/sid/files.cmake)
set(xspe_sid_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_sid_saved})
xspe_eval_test(dev_sid ${XSPE_CORE} ${xspe_sid_files} ${CMAKE_CURRENT_LIST_DIR}/sid.lisp)
