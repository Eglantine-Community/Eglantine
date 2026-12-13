# SPDX-License-Identifier: GPL-3.0-or-later
# Ports of general-purpose pins (gpio.lisp), on the baseline device
# (src/dev/dev): a vendor's block (Tegra's GPIO) derives from it and adds
# its register layout.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gpio.lisp)
