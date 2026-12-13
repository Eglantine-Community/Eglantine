# SPDX-License-Identifier: GPL-3.0-or-later
# Atari POKEY (C012294) 4-channel poly audio, RNG & timer IRQ chip (src/dev/audio/pokey, package DEV.AUDIO.POKEY).
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/pokey.lisp)
