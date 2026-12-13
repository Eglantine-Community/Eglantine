# SPDX-License-Identifier: GPL-3.0-or-later
# A scanout (fb.lisp): the surface a display engine reads out each frame,
# on the baseline device (src/dev/dev). Tegra's DC derives from it.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/fb.lisp)
