# SPDX-License-Identifier: GPL-3.0-or-later
# Yamaha YM2151 OPM 8-ch 4-op FM synth (src/dev/audio/ym2151), in a build whose machine loads it (cps1).
if(XSPE_YM2151)
    xspe_eval_test(dev_ym2151 ${XSPE_CORE} ${XSPE_YM2151} ${CMAKE_CURRENT_LIST_DIR}/ym2151.lisp)
endif()
