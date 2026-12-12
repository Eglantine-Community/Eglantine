# SPDX-License-Identifier: GPL-3.0-or-later
# brainfuck (src/isa/bf): each command of every model on sample states, the bracket table against
# the definition of a match, and [ESO-BF]'s programs (bf_sem); programs run by the interpreters
# (ctil --eval, and lowered to C).
set(bf_isa_t ${CMAKE_CURRENT_LIST_DIR})
# every model, in one order, whatever XSPE_BF_MODELS the build has
xspe_bf_files(XSPE_BF_ALL "mul93;bf8z;bf8m;bf32;bfi93")
xspe_eval_test(bf_sem ${XSPE_CORE} ${XSPE_BF_ALL} ${bf_isa_t}/sem.lisp)
xspe_eval_test(bf_prog ${XSPE_CORE} ${XSPE_BF_ALL} ${bf_isa_t}/prog.lisp ${bf_isa_t}/run.lisp)
xspe_lower_test(bf ${XSPE_CORE} ${XSPE_BF_ALL} ${bf_isa_t}/prog.lisp)
