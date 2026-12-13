# SPDX-License-Identifier: GPL-3.0-or-later
# MOS 6522 VIA (src/dev/io/m6522), in a build whose machine loads it (bbcmicro).
if(XSPE_M6522)
    xspe_eval_test(dev_m6522 ${XSPE_CORE} ${XSPE_M6522} ${CMAKE_CURRENT_LIST_DIR}/m6522.lisp)
endif()
