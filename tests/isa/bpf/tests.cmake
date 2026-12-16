# SPDX-License-Identifier: GPL-3.0-or-later
# bpf_regen compares both models against the pinned upstream sources.
foreach(test enc cost sem)
    add_test(NAME bpf_${test} COMMAND $<TARGET_FILE:ctil> @${xspe_ctil_optdir}/bpf_${test}.rsp
        --eval ${xspe_ctil_cache_args} ${XSPE_CORE} ${XSPE_BPF} ${CMAKE_CURRENT_LIST_DIR}/${test}.lisp)
endforeach()
xspe_lower_test(bpf ${XSPE_CORE} ${XSPE_BPF} ${CMAKE_CURRENT_LIST_DIR}/prog.lisp)
