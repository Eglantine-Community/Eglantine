# SPDX-License-Identifier: GPL-3.0-or-later
# The TPU v1 (src/isa/tpu): the five key instructions and the choices of sem.lisp (tpu_sem); our program of
# two layers, run by the interpreter and lowered to C (tpu_prog, lower_tpu).
set(tpu_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(tpu_sem ${XSPE_CORE} ${XSPE_TPU} ${tpu_t}/sem.lisp)
xspe_eval_test(tpu_prog ${XSPE_CORE} ${XSPE_TPU} ${tpu_t}/prog.lisp ${tpu_t}/run.lisp)
xspe_lower_test(tpu ${XSPE_CORE} ${XSPE_TPU} ${tpu_t}/prog.lisp)
