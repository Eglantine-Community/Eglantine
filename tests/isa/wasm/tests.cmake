# SPDX-License-Identifier: GPL-3.0-or-later
# wasm_regen is registered by tools/isagen/sources.cmake.
foreach(test enc sem)
    add_test(NAME wasm_${test} COMMAND $<TARGET_FILE:ctil> @${xspe_ctil_optdir}/wasm_${test}.rsp
        --eval ${xspe_ctil_cache_args} ${XSPE_CORE} ${XSPE_WASM} ${CMAKE_CURRENT_LIST_DIR}/${test}.lisp)
endforeach()
xspe_lower_test(wasm ${XSPE_CORE} ${XSPE_WASM} ${CMAKE_CURRENT_LIST_DIR}/prog.lisp)
