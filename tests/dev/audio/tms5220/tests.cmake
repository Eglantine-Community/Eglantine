# SPDX-License-Identifier: GPL-3.0-or-later
# Texas Instruments TMS5220 LPC-10 speech synthesizer (src/dev/audio/tms5220), tested standalone.
set(xspe_tms5220_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/tms5220/files.cmake)
set(xspe_tms5220_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_tms5220_saved})
xspe_eval_test(dev_tms5220 ${XSPE_CORE} ${xspe_tms5220_files} ${CMAKE_CURRENT_LIST_DIR}/tms5220.lisp)
