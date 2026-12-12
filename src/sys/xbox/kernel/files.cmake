# SPDX-License-Identifier: GPL-3.0-or-later
# The Xbox kernel's exports (README.md), a service area of the mle mode (../machine.cmake). The machine
# (src/sys/xbox) does not depend on it: it calls its hooks (xbox-export, xbox-kcall, hle-boot, hle-tick,
# hle-vblank, hle-say-summary), which do little without it. In load order: the package, the exports' table
# (gen/, made by tools/isagen/xkgen.lisp from nxdk), the calls' ABI, the kernel's data, the bodies; the last file makes the
# dispatch.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/exports.lisp
    ${CMAKE_CURRENT_LIST_DIR}/abi.lisp
    ${CMAKE_CURRENT_LIST_DIR}/data.lisp
    ${CMAKE_CURRENT_LIST_DIR}/thread.lisp
    ${CMAKE_CURRENT_LIST_DIR}/obj.lisp
    ${CMAKE_CURRENT_LIST_DIR}/mm.lisp
    ${CMAKE_CURRENT_LIST_DIR}/io.lisp
    ${CMAKE_CURRENT_LIST_DIR}/misc.lisp
    ${CMAKE_CURRENT_LIST_DIR}/last.lisp)
