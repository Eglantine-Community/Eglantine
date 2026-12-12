# SPDX-License-Identifier: GPL-3.0-or-later
# The Sony SPC700 CPU (src/isa/spc700): evaluated and C99-lowered tests.
set(spc700_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(spc700_sem ${XSPE_CORE} ${XSPE_SPC700} ${spc700_t}/sem.lisp)
xspe_lower_test(spc700 ${XSPE_CORE} ${XSPE_SPC700} ${spc700_t}/low.lisp)
