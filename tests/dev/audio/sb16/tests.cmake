# SPDX-License-Identifier: GPL-3.0-or-later
# The Sound Blaster (src/dev/audio/sb16) in every build: DSP command sequences, its DMA and IRQs through src/dev/bus/isa's
# 8237s, the mixer, the MPU-401, the OPL's timers (dev_sb16).
set(xspe_sb16_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/bus/isa/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/opl/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/sb16/files.cmake)
set(xspe_sb16_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_sb16_saved})
xspe_eval_test(dev_sb16 ${XSPE_CORE} ${XSPE_LIB} ${xspe_sb16_files} ${CMAKE_CURRENT_LIST_DIR}/sb.lisp
    ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
