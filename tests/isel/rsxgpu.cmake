# SPDX-License-Identifier: GPL-3.0-or-later
# Differential GPU test of the RSX/SPIR-V translation: tests/isel/rsxgpu.lisp
# (ctil --eval) prints the cases (fileout.lisp, loaded before the test's file), this writes them in OUT
# (xspe_files_from_out: ctil's run cache keeps such a run), gpurun.c runs them on the device and
# compares with the reference interpreters. Prints "SKIP: ..." without a device.
# cmake -DCTIL=... -DCC=... -DVKINC=... -DVKLIB=... -DINPUT="files" -DOUT=dir -DRUNNER=gpurun.c -P rsxgpu.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} ${CMAKE_CURRENT_LIST_DIR}/fileout.lisp ${test}
    OUTPUT_FILE ${OUT}/ctil.out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    xspe_printed_text(${OUT}/ctil.out out)
    message(FATAL_ERROR "ctil failed (${rc}): ${out}${err}")
endif()
xspe_files_from_out(${OUT}/ctil.out ${OUT})
execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -I${VKINC} ${RUNNER} ${VKLIB} -lm
        -o ${OUT}/gpurun
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling gpurun failed: ${err}")
endif()
execute_process(COMMAND ${OUT}/gpurun ${OUT} OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
message("${out}${err}")
if(out MATCHES "SKIP: ")
    return()
endif()
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the GPU and the interpreters differ")
endif()
