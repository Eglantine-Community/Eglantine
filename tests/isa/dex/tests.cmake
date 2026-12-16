# SPDX-License-Identifier: GPL-3.0-or-later
# The generator test dex_regen lives in tools/isagen/sources.cmake.
foreach(test enc sem)
    add_test(NAME dex_${test} COMMAND $<TARGET_FILE:ctil> @${xspe_ctil_optdir}/dex_${test}.rsp
        --eval ${xspe_ctil_cache_args} ${XSPE_CORE} ${XSPE_DEX} ${CMAKE_CURRENT_LIST_DIR}/${test}.lisp)
endforeach()
xspe_lower_test(dex ${XSPE_CORE} ${XSPE_DEX} ${CMAKE_CURRENT_LIST_DIR}/prog.lisp)
