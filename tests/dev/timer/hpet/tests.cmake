# SPDX-License-Identifier: GPL-3.0-or-later
# The IA-PC HPET (src/dev/timer/hpet), in every build: the files it stands on (src/dev/dev)
# and its own, a timer of the test's own. dev_hpet evaluates tests/dev/timer/hpet/hpet.lisp.
set(xspe_hpet_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/timer/hpet/files.cmake)
set(xspe_hpet_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_hpet_saved})
xspe_eval_test(dev_hpet ${XSPE_CORE} ${XSPE_LIB} ${xspe_hpet_files} ${CMAKE_CURRENT_LIST_DIR}/hpet.lisp
    ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
