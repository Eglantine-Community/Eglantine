# SPDX-License-Identifier: GPL-3.0-or-later
# Texas Instruments SN76489 / SN76496 Digital Complex Sound Generator (sn76489.lisp):
# 3x 10-bit square-wave tone channels + 1x LFSR noise channel (white/periodic),
# 4-bit logarithmic attenuation (2 dB/step), latch/data write protocol.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sn76489.lisp)
