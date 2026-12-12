# SPDX-License-Identifier: GPL-3.0-or-later
# HP Saturn (src/isa/saturn): the generated table against [SASM]'s codes, each kind of instruction on
# values worked out from [SASM]'s chapter 6 (saturn_sem); our program run by the interpreter (ctil --eval,
# and lowered to C).
set(saturn_isa_t ${CMAKE_CURRENT_LIST_DIR})
# every model, in one order, whatever XSPE_SATURN_MODELS the build has
xspe_saturn_files(XSPE_SATURN_ALL "lr2;lk7;lf2")
xspe_eval_test(saturn_sem ${XSPE_CORE} ${XSPE_SATURN_ALL} ${saturn_isa_t}/sem.lisp)
xspe_eval_test(saturn_prog ${XSPE_CORE} ${XSPE_SATURN_ALL} ${saturn_isa_t}/prog.lisp ${saturn_isa_t}/run.lisp)
xspe_lower_test(saturn ${XSPE_CORE} ${XSPE_SATURN_ALL} ${saturn_isa_t}/prog.lisp)
