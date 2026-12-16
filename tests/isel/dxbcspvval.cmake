# SPDX-License-Identifier: GPL-3.0-or-later
# Translate DXBC -> SPIR-V with ctil, compare byte for byte against golden .spv,
# and validate with spirv-val --target-env vulkan1.1 when found.
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
file(MAKE_DIRECTORY ${OUT})
# the run prints the file (fileout.lisp, loaded before the test's file), which this writes in OUT
# (xspe_files_from_out): ctil's run cache keeps such a run
file(WRITE ${OUT}/out-ctil.lisp "(setf (symbol-value (quote isel::*dxbcspv-out*)) \"dxbcspv-ctil.spv\")\n")
file(REMOVE ${OUT}/dxbcspv-ctil.spv)
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} ${CMAKE_CURRENT_LIST_DIR}/fileout.lisp
        ${OUT}/out-ctil.lisp ${test}
    OUTPUT_FILE ${OUT}/ctil.out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
xspe_files_from_out(${OUT}/ctil.out ${OUT})
if(ACCEPT)
    file(COPY_FILE ${OUT}/dxbcspv-ctil.spv ${EXPECTED})
    message("accepted ${EXPECTED}")
    set(ref ${EXPECTED})
else()
    set(ref ${EXPECTED})
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/dxbcspv-ctil.spv ${ref}
    RESULT_VARIABLE d)
if(NOT d EQUAL 0)
    message(FATAL_ERROR "ctil wrote another SPIR-V module than ${ref} (${OUT}/dxbcspv-ctil.spv)")
endif()
if(VAL)
    execute_process(COMMAND ${VAL} --target-env vulkan1.1 ${OUT}/dxbcspv-ctil.spv
        ERROR_VARIABLE err OUTPUT_VARIABLE out RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "spirv-val rejects translated module: ${out}${err}")
    endif()
else()
    message(STATUS "spirv-val not found: dxbc->spv module not validated")
endif()
