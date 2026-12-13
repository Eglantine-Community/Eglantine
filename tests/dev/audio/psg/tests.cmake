# SPDX-License-Identifier: GPL-3.0-or-later
# The Game Boy's four sound channels (src/dev/audio/psg), in a build whose machine has them (the Game Boy, the GBA):
# the channels driven by register number on the test's clock, with no machine around them.
if(XSPE_PSG)
    xspe_eval_test(dev_psg ${XSPE_CORE} ${XSPE_PSG} ${CMAKE_CURRENT_LIST_DIR}/psg.lisp)
endif()
