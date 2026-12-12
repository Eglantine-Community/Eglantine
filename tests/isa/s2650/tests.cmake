# SPDX-License-Identifier: GPL-3.0-or-later
# The Signetics 2650 8-bit CPU (src/isa/s2650): evaluated and C99-lowered tests.
set(s2650_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(s2650_sem ${XSPE_CORE} ${XSPE_S2650} ${s2650_t}/sem.lisp)
xspe_lower_test(s2650 ${XSPE_CORE} ${XSPE_S2650} ${s2650_t}/low.lisp)
