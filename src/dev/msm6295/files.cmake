# SPDX-License-Identifier: GPL-3.0-or-later
# OKI MSM6295 4-channel 4-bit ADPCM voice synthesizer (msm6295.lisp):
# authentic 49-step OKI ADPCM decoder, 128-phrase ROM table lookup, 4-channel
# command/stop/status protocol, 9-step logarithmic attenuation and mixed output.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/msm6295.lisp)
