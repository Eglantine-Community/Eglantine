# SPDX-License-Identifier: GPL-3.0-or-later
# Yamaha YM2151 (OPM) 8-channel 4-operator stereo FM synthesizer (ym2151.lisp):
# 256-register OPM map, Timer A/B with IRQ line, 32-operator phase & ADSR
# envelope generators, feedback, all 8 FM algorithms, Ch7 noise and L/R pan.
include(${CMAKE_CURRENT_LIST_DIR}/../fm/files.cmake)
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/ym2151.lisp)
