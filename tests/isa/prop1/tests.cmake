# SPDX-License-Identifier: GPL-3.0-or-later
# The Propeller 1 (src/isa/prop1): encodings and instructions on sample states (prop1_sem); our program
# evaluated and lowered to C (prop1_prog, lower_prop1); the host role: the tiles and our program (prop1_host).
set(prop1_isa_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(prop1_sem ${XSPE_CORE} ${XSPE_PROP1} ${prop1_isa_t}/sem.lisp)
xspe_eval_test(prop1_host ${XSPE_CORE} ${XSPE_PROP1} ${XSPE_ISEL_CORE} ${XSPE_ISEL_PROP1} ${prop1_isa_t}/host.lisp)
xspe_eval_test(prop1_prog ${XSPE_CORE} ${XSPE_PROP1} ${prop1_isa_t}/prog.lisp ${prop1_isa_t}/run.lisp)
xspe_lower_test(prop1 ${XSPE_CORE} ${XSPE_PROP1} ${prop1_isa_t}/prog.lisp)
