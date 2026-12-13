# SPDX-License-Identifier: GPL-3.0-or-later
# Shared Yamaha FM synthesis core (src/dev/audio/fm/README.md):
# quarter-sine / exponential attenuation tables, OPM/OPN Timer A/B, 4-op key/ADSR/algorithm
# helpers (dev.audio.fm). Idempotent when included by multiple FM chips in one build.
set(_xspe_dev_audio_fm_files
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/fm.lisp)
foreach(_f IN LISTS _xspe_dev_audio_fm_files)
    if(NOT "${_f}" IN_LIST XSPE_LISP)
        list(APPEND XSPE_LISP "${_f}")
    endif()
endforeach()
