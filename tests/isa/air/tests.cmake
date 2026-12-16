# SPDX-License-Identifier: GPL-3.0-or-later
# Apple Metal IR (AIR 2.9): semantics, cost models, binary emitter, and GPU hardware checks.
set(air_dir ${CMAKE_CURRENT_LIST_DIR})

# Behavioral semantics against src/core/float.lisp and shade.lisp
xspe_eval_test(air_sem ${XSPE_CORE} ${XSPE_AIR} ${air_dir}/sem.lisp)

# Generic and Apple M5 cost models
xspe_eval_test(air_cost ${XSPE_CORE} ${XSPE_AIR}
    ${PROJECT_SOURCE_DIR}/src/isa/air/cost/apple-m5.lisp
    ${air_dir}/cost.lisp)

# Binary AIR 2.9 + MTLB emitter for vertex (invariant pos), fragment ([[color(0)]]), and compute
xspe_eval_test(air_emit ${XSPE_CORE} ${XSPE_AIR} ${air_dir}/emit.lisp)

# Bidirectional generic matching (SPIR-V -> AIR and AIR -> SPIR-V) via src/isel
xspe_eval_test(air_bidir ${XSPE_CORE} ${XSPE_SPIRV} ${XSPE_AIR} ${XSPE_ISEL_CORE} ${XSPE_ISEL_SPV} ${air_dir}/bidir.lisp)

if(APPLE)
    find_program(XSPE_METAL_READOBJ metal-readobj)
    find_program(XSPE_LLVM_DIS llvm-dis HINTS /opt/homebrew/opt/llvm/bin)
    add_test(NAME air_val
        COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} -DCTIL_OPTS=@${xspe_ctil_optdir}/air_val.rsp ${XSPE_CC_ARG}
            "-DLISP=${XSPE_CORE};${XSPE_AIR}" -DEMIT=${air_dir}/emit.lisp
            -DTESTSRC=${air_dir}/val_test.m -DOUT=${CMAKE_CURRENT_BINARY_DIR}/airval
            -DREADOBJ=${XSPE_METAL_READOBJ} -DLLVMDIS=${XSPE_LLVM_DIS}
            -P ${air_dir}/val.cmake)
    set_tests_properties(air_val PROPERTIES RUN_SERIAL TRUE)

    add_test(NAME air_math_strict
        COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} -DCTIL_OPTS=@${xspe_ctil_optdir}/air_math_strict.rsp ${XSPE_CC_ARG}
            "-DLISP=${XSPE_CORE};${XSPE_AIR}" -DGEN=${air_dir}/math_strict.lisp
            -DTESTSRC=${air_dir}/math_strict.m -DOUT=${CMAKE_CURRENT_BINARY_DIR}/airmath
            -P ${air_dir}/math_strict.cmake)
    set_tests_properties(air_math_strict PROPERTIES RUN_SERIAL TRUE)
endif()
