# SPDX-License-Identifier: GPL-3.0-or-later
# Motorola MC6845 / Hitachi HD6845S CRT Controller (mc6845.lisp):
# 18 programmable raster/character-row timing registers (R0-R17), 14-bit
# display start / cursor / light-pen addresses, scanline raster/row counter,
# display-enable and VSync signal generation.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/mc6845.lisp)
