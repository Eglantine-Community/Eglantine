# SPDX-License-Identifier: GPL-3.0-or-later
# Atari POKEY (src/dev/audio/pokey), in a build whose machine loads it.
if(XSPE_POKEY)
    xspe_eval_test(dev_pokey ${XSPE_CORE} ${XSPE_POKEY} ${CMAKE_CURRENT_LIST_DIR}/pokey.lisp)
endif()
