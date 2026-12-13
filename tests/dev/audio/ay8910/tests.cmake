# SPDX-License-Identifier: GPL-3.0-or-later
# General Instrument AY-3-8910 / YM2149 PSG (src/dev/audio/ay8910), in a build whose machine loads it (msx1).
if(XSPE_AY8910)
    xspe_eval_test(dev_ay8910 ${XSPE_CORE} ${XSPE_AY8910} ${CMAKE_CURRENT_LIST_DIR}/ay8910.lisp)
endif()
