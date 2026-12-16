# SPDX-License-Identifier: GPL-3.0-or-later
# isel_ussespv_val: the USSE translator's modules (tests/isel/usselow.lisp) through spirv-val (Vulkan 1.0, or
# the environment SPV_ENV names: vulkan1.2 for SM53's, isel_sm53spv_val).
# cmake -DCTIL=... -DCC=... -DVAL=... -DINPUT="files" -DOUT=dir [-DSPV_ENV=vulkan1.2] -P usseval.cmake. Prints "SKIP: "
# without spirv-val. The run prints the modules (fileout.lisp, loaded before the test's file, and *USSEVAL-DIR*
# bound asks for them) and this writes them in OUT (xspe_files_from_out): ctil's run cache keeps such a run.
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
if(NOT VAL)
    message("SKIP: no spirv-val")
    return()
endif()
if(NOT SPV_ENV)
    set(SPV_ENV vulkan1.0)
endif()
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
file(WRITE ${OUT}/dir.lisp "(defvar isel::*usseval-dir* t)\n")
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} ${CMAKE_CURRENT_LIST_DIR}/fileout.lisp ${OUT}/dir.lisp
        ${test}
    OUTPUT_FILE ${OUT}/ctil.out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    xspe_printed_text(${OUT}/ctil.out out)
    message(FATAL_ERROR "ctil failed (${rc}): ${out}${err}")
endif()
xspe_files_from_out(${OUT}/ctil.out ${OUT})
file(GLOB modules ${OUT}/*.spv)
list(LENGTH modules n)
if(n EQUAL 0)
    message(FATAL_ERROR "no module written")
endif()
foreach(m ${modules})
    execute_process(COMMAND ${VAL} --target-env ${SPV_ENV} ${m} ERROR_VARIABLE err OUTPUT_VARIABLE out RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "spirv-val: ${m}: ${out}${err}")
    endif()
endforeach()
message("${n} modules valid")
