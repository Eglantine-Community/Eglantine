# SPDX-License-Identifier: GPL-3.0-or-later
# Runs tests/isa/spirv/shade.lisp and validates every emitted SPIR-V binary with spirv-val.
# cmake -DCTIL=... -DVAL=spirv-val "-DINPUT=..." -DOUT=dir -P shadeval.cmake
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
file(MAKE_DIRECTORY "${OUT}")
set(prefix "${OUT}/shade")
file(WRITE "${OUT}/spv-out.lisp" "(defvar isa.spirv::*spv-out* \"${prefix}\")\n")
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${INPUT} "${OUT}/spv-out.lisp" "${test}"
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}\n${out}")
endif()
if(VAL)
    foreach(suffix ftz_nocontract plain_no_fc txq_2d_array txq_dims)
        set(spv "${prefix}.${suffix}.spv")
        if(NOT EXISTS "${spv}")
            message(FATAL_ERROR "missing emitted SPIR-V module: ${spv}")
        endif()
        execute_process(COMMAND "${VAL}" --target-env vulkan1.3 "${spv}"
            OUTPUT_VARIABLE vo ERROR_VARIABLE ve RESULT_VARIABLE vrc)
        if(NOT vrc EQUAL 0)
            message(FATAL_ERROR "spirv-val failed on ${spv}: ${vo}${ve}")
        endif()
    endforeach()
    message(STATUS "spirv-val: 4/4 shade SPIR-V modules valid")
endif()
