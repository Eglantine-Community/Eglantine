# SPDX-License-Identifier: GPL-3.0-or-later
# OKI MSM6295 4-channel ADPCM (src/dev/audio/msm6295), in a build whose machine loads it (cps1).
if(XSPE_MSM6295)
    xspe_eval_test(dev_msm6295 ${XSPE_CORE} ${XSPE_MSM6295} ${CMAKE_CURRENT_LIST_DIR}/msm6295.lisp)
endif()
