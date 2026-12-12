# SPDX-License-Identifier: GPL-3.0-or-later
# The Intel MCS-48 MCU (src/isa/mcs48): evaluated and C99-lowered tests.
set(mcs48_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(mcs48_sem ${XSPE_CORE} ${XSPE_MCS48} ${mcs48_t}/sem.lisp)
xspe_lower_test(mcs48 ${XSPE_CORE} ${XSPE_MCS48} ${mcs48_t}/low.lisp)
