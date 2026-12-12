# SPDX-License-Identifier: GPL-3.0-or-later
# Texas Instruments TMS9918A Video Display Processor (tms9918.lisp):
# 16 KiB VRAM, 8 control registers, status register (F/5S/C), Graphics I,
# Graphics II, Text and Multicolor modes, 32 hardware sprites (8x8 / 16x16,
# 2x magnify, early clock, 4-per-line limit), and 256x192 RGB scanline renderer.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/tms9918.lisp)
