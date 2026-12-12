# SPDX-License-Identifier: GPL-3.0-or-later
# The Apollo Guidance Computer, Block II (src/isa/agc): each instruction on sample states with the manuals'
# worked examples (agc_sem); our program evaluated and lowered to C (agc_prog, lower_agc); the host role:
# the tiles, each instruction covered and run as host code, and our program covered (agc_host).
set(agc_isa_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(agc_sem ${XSPE_CORE} ${XSPE_AGC} ${agc_isa_t}/sem.lisp)
xspe_eval_test(agc_prog ${XSPE_CORE} ${XSPE_AGC} ${agc_isa_t}/prog.lisp ${agc_isa_t}/run.lisp)
xspe_lower_test(agc ${XSPE_CORE} ${XSPE_AGC} ${agc_isa_t}/prog.lisp)
xspe_eval_test(agc_host ${XSPE_CORE} ${XSPE_AGC} ${XSPE_ISEL_CORE} ${XSPE_ISEL_AGC} ${agc_isa_t}/host.lisp)
