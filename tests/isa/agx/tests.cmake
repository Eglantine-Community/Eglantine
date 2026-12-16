# SPDX-License-Identifier: GPL-3.0-or-later
# Apple's GPUs (src/isa/agx): the tables Mesa's Asahi driver gives, the AGX as a guest and as a raw host, and the
# loop through Mesa (src/isa/agx/README.md, "The loop through Mesa").
set(agx_t ${CMAKE_CURRENT_LIST_DIR})
set(agx_src ${PROJECT_SOURCE_DIR}/src/isa/agx)
# the decoder and the encoder on the words of Mesa's own compile of vkfill.comp
xspe_eval_test(agx_tables ${XSPE_CORE} ${XSPE_AGX} ${agx_t}/tables.lisp)
# the guest runs Mesa's compile of vkfill.comp from a control stream of our own
xspe_eval_test(agx_exec ${XSPE_CORE} ${XSPE_AGX} ${agx_t}/exec.lisp)
# concrete execution tests across all AGX instruction groups (136/136)
xspe_eval_test(agx_sem ${XSPE_CORE} ${XSPE_AGX} ${agx_t}/sem.lisp)
# the raw host's DRM steps (drm.lisp) on the guest (devref.lisp): the same work, our own AGX program; its hash is
# the one of the loop through Mesa
xspe_eval_test(agx_host ${XSPE_CORE} ${XSPE_AGX} ${agx_src}/devref.lisp ${agx_t}/hostrun.lisp)
# A test that needs the Mesa fork (XSPE_AGX_MESA_SRC, XSPE_AGX_MESA_BUILD) runs agxskip.cmake without it: the
# test prints why and ctest counts it as skipped.
function(agx_mesa_test name need)
    if("${${need}}" STREQUAL "")
        add_test(NAME ${name} COMMAND ${CMAKE_COMMAND} -DNEED=${need} -P ${agx_t}/agxskip.cmake)
        set_tests_properties(${name} PROPERTIES SKIP_RETURN_CODE 77)
    else()
        add_test(NAME ${name} COMMAND ${ARGN})
    endif()
    set_tests_properties(${name} PROPERTIES TIMEOUT 60 LABELS agx)
endfunction()
# (a list in one argument goes through the function with $<SEMICOLON>)
function(agx_list out)
    string(REPLACE ";" "$<SEMICOLON>" l "${ARGN}")
    set(${out} "${l}" PARENT_SCOPE)
endfunction()
# kmd.lisp's structs, numbers and constants against the fork's asahi_drm.h and drm.h
agx_list(agx_in ${XSPE_CORE} ${XSPE_AGX} ${agx_t}/kmdlayout.lisp)
agx_mesa_test(agx_kmd_layout XSPE_AGX_MESA_SRC
    ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} ${XSPE_CC_ARG} -DDRMINC=${XSPE_AGX_MESA_SRC}/include/drm-uapi
        "-DINPUT=${agx_in}"
        -DOUT=${CMAKE_CURRENT_BINARY_DIR}/agx_kmd_layout -P ${PROJECT_SOURCE_DIR}/tests/isa/i915/kmdlayout.cmake)
# gen/ against a fresh run of its generator: agx_<part>_regen (tools/isagen/sources.cmake)
# the loop through Mesa: vkfill on Mesa's Asahi driver, answered by the guest lowered to C (agxshim.c); the hash
# of the result is the evaluated guest's (agx_exec, the same N, MUL and ADD)
find_program(XSPE_GLSLANG glslangValidator)
if("${XSPE_AGX_MESA_SRC}" STREQUAL "")
    set(agx_loop_need XSPE_AGX_MESA_SRC)
else()
    set(agx_loop_need XSPE_AGX_MESA_BUILD)
endif()
agx_list(agx_loop_in ${XSPE_CORE} ${XSPE_AGX} ${agx_t}/shim.lisp)
foreach(c "64;3;7;5127144c" "1024;5;11;5044c7f5")
    list(GET c 0 n)
    list(GET c 1 mul)
    list(GET c 2 add)
    list(GET c 3 hash)
    agx_mesa_test(agx_mesa_vkfill_${n} ${agx_loop_need}
        ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} ${XSPE_CC_ARG} "-DINPUT=${agx_loop_in}"
            -DMESA_SRC=${XSPE_AGX_MESA_SRC} -DMESA_BUILD=${XSPE_AGX_MESA_BUILD} -DT=${agx_t}
            -DRT=${PROJECT_SOURCE_DIR}/tools/ctil/resolute/common -DOUT=${CMAKE_CURRENT_BINARY_DIR}/agx_mesa_vkfill_${n}
            -DGLSLANG=${XSPE_GLSLANG} -DN=${n} -DMUL=${mul} -DADD=${add} -DEXPECT_HASH=${hash}
            -P ${agx_t}/agxloop.cmake)
endforeach()
