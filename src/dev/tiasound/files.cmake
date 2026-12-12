# SPDX-License-Identifier: GPL-3.0-or-later
# Atari TIA 2-channel polynomial audio synthesizer (tiasound.lisp):
# AUDC0/1, AUDF0/1, AUDV0/1, 4/5/9-bit LFSR polynomial modes and div-by-3/31 dividers.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/tiasound.lisp)
