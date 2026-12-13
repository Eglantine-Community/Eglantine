# SPDX-License-Identifier: GPL-3.0-or-later
# Motorola MC6821 PIA (src/dev/io/m6821), in a build whose machine loads it.
if(XSPE_M6821)
    xspe_eval_test(dev_m6821 ${XSPE_CORE} ${XSPE_M6821} ${CMAKE_CURRENT_LIST_DIR}/m6821.lisp)
endif()
