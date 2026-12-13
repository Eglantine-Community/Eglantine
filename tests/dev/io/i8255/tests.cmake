# SPDX-License-Identifier: GPL-3.0-or-later
# Intel 8255A PPI (src/dev/io/i8255), in a build whose machine loads it (msx1).
if(XSPE_I8255)
    xspe_eval_test(dev_i8255 ${XSPE_CORE} ${XSPE_I8255} ${CMAKE_CURRENT_LIST_DIR}/i8255.lisp)
endif()
