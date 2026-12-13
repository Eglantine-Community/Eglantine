# SPDX-License-Identifier: GPL-3.0-or-later
# Atari TIA 2-channel polynomial audio (src/dev/audio/tiasound), tested standalone in every build.
set(xspe_tiasound_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/tiasound/files.cmake)
set(xspe_tiasound_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_tiasound_saved})
xspe_eval_test(dev_tiasound ${XSPE_CORE} ${xspe_tiasound_files} ${CMAKE_CURRENT_LIST_DIR}/tiasound.lisp)
