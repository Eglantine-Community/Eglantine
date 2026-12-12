# SPDX-License-Identifier: GPL-3.0-or-later
# Malbolge (src/isa/malbolge): the tables, the ternary operations, the loader and the steps of both
# models against [MBSPEC], [ESO-MB], [ESO-MU] and an oracle's values (malbolge_sem), and programs
# run by the interpreters (ctil --eval, and lowered to C).
set(malbolge_isa_t ${CMAKE_CURRENT_LIST_DIR})
# both models, in one order, whatever XSPE_MALBOLGE_MODELS the build has
xspe_malbolge_files(XSPE_MALBOLGE_ALL "classic;unshack")
xspe_eval_test(malbolge_sem ${XSPE_CORE} ${XSPE_MALBOLGE_ALL} ${malbolge_isa_t}/sem.lisp)
xspe_eval_test(malbolge_prog ${XSPE_CORE} ${XSPE_MALBOLGE_ALL} ${malbolge_isa_t}/prog.lisp ${malbolge_isa_t}/run.lisp)
xspe_lower_test(malbolge ${XSPE_CORE} ${XSPE_MALBOLGE_ALL} ${malbolge_isa_t}/prog.lisp)
