# SPDX-License-Identifier: GPL-3.0-or-later
# A block medium (blk.lisp): a host image, raw or an Android sparse image,
# under a write overlay in the wide space. Every device over an image takes
# its blocks from it (src/dev/storage/sdcard, src/dev/storage/ata): a machine lists it before
# them among its device areas.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/blk.lisp)
