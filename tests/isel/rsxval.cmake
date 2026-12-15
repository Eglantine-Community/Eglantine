# SPDX-License-Identifier: GPL-3.0-or-later
# Translate tests/isel/rsxval.lisp's programs with ctil (--eval), compare its
# listing with the golden file EXPECTED, and validate every module written
# with spirv-val (Vulkan 1.2: float controls).
# cmake -DCTIL=... -DVAL=<spirv-val> -DINPUT="files" -DOUT=dir -DEXPECTED=... [-DACCEPT=ON] -P rsxval.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../goldcmp.cmake)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
file(WRITE ${OUT}/dir.lisp "(defvar isel::*rsxval-dir* \"${OUT}\")\n")
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${INPUT} ${OUT}/dir.lisp ${test}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${out}${err}")
endif()
golden_check("${out}" ${EXPECTED})
if(NOT VAL)
    message(STATUS "spirv-val not found: modules not validated")
    return()
endif()
file(GLOB modules ${OUT}/*.spv)
set(bad "")
foreach(m ${modules})
    execute_process(COMMAND ${VAL} --target-env vulkan1.2 ${m} OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE r)
    if(NOT r EQUAL 0)
        get_filename_component(n ${m} NAME)
        string(APPEND bad "${n}: ${o}${e}\n")
    endif()
endforeach()
if(bad)
    message(FATAL_ERROR "spirv-val rejects:\n${bad}")
endif()
list(LENGTH modules n)
message("${n} modules valid")
