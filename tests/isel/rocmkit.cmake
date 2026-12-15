# SPDX-License-Identifier: GPL-3.0-or-later
# rdna_kit_gpu: a kit's dispatch through ROCm, lowered whole (tests/isel/sm53rxkit.lisp): ctil --emit with the
# unix and hsa resolutes, the C compiled against ROCm's headers and run with the runtime of ROCM (KIT_HSA_RUNTIME).
#   cmake -DCC=<cc> -DROCM=<prefix> -DRT=<resolute dir> -DCTIL=<ctil> [-DPREFIX=<p>] -DOUT=<dir> "-DINPUT=<files>"
#         -P rocmkit.cmake
# Prints "SKIP: why" without ROCm (XSPE_ROCM_DIR), /dev/kfd or a GPU agent; fails unless every program the
# translator must take ran on the device and agrees with the interpreter.
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../prefix.cmake)
if(NOT ROCM)
    message("SKIP: no ROCm runtime: configure with -DXSPE_ROCM_DIR=<a prefix with lib/libhsa-runtime64.so.1 and "
        "include/hsa/hsa.h>")
    return()
endif()
foreach(f lib/libhsa-runtime64.so.1 include/hsa/hsa.h)
    if(NOT EXISTS ${ROCM}/${f})
        message("SKIP: XSPE_ROCM_DIR=${ROCM} has no ${f}")
        return()
    endif()
endforeach()
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --emit ${OUT}/kit.c -R unix,hsa ${ctil_prefix} ${INPUT}
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-variable
        -Wno-unused-label -Wno-unused-parameter -Wno-unused-function -Wno-unused-but-set-variable ${cc_prefix}
        -I${RT}/common -I${RT}/unix -I${RT}/hsa -I${ROCM}/include ${OUT}/kit.c ${RT}/unix/unix.c ${RT}/unix/media.c ${RT}/unix/oss.c
        ${RT}/hsa/hsa.c -lm -pthread -ldl -o ${OUT}/kit
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the generated C with the hsa resolute failed (${rc}): ${err}${out}")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E env ${prefix_env}_HSA_RUNTIME=${ROCM}/lib/libhsa-runtime64.so.1 ${OUT}/kit
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
message("${out}${err}")
if(out MATCHES "SKIP: ")
    return()
endif()
if(NOT rc EQUAL 0 OR out MATCHES "FAIL: " OR NOT out MATCHES "programs the translator must take ran through ROCm and agree")
    message(FATAL_ERROR "the lowered kit's dispatches through ROCm did not all agree with the interpreter (${rc})")
endif()
