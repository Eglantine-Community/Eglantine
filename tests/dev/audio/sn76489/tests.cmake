# SPDX-License-Identifier: GPL-3.0-or-later
# Texas Instruments SN76489 PSG (src/dev/audio/sn76489), in a build whose machine loads it (coleco).
if(XSPE_SN76489)
    xspe_eval_test(dev_sn76489 ${XSPE_CORE} ${XSPE_SN76489} ${CMAKE_CURRENT_LIST_DIR}/sn76489.lisp)
endif()
