# SPDX-License-Identifier: GPL-3.0-or-later
# Motorola MC6845 CRTC (src/dev/video/mc6845), in a build whose machine loads it (cpc, bbcmicro).
if(XSPE_MC6845)
    xspe_eval_test(dev_mc6845 ${XSPE_CORE} ${XSPE_MC6845} ${CMAKE_CURRENT_LIST_DIR}/mc6845.lisp)
endif()
