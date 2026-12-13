# SPDX-License-Identifier: GPL-3.0-or-later
# QEMU's firmware configuration device (fwcfg.lisp): items by key, the file directory, the DMA interface. A machine lists dev/dev before it.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/fwcfg.lisp)
