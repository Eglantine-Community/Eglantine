# SPDX-License-Identifier: GPL-3.0-or-later
# Compiles GRV RVSDG shaders via GRVSM89, emits C with grv_hw.lisp against d3dkmt + d3dkmt_nv resolutes,
# and verifies live RTX 4090 GPU hardware execution.
#
# cmake -DCTIL=... -DCTIL_OPTS=... -DCTIL_GEN_OPTS=... -DCC=... -DRT=<resolute dir> "-DGEN_INPUT=..." "-DINPUT=..." -DOUT=<dir> [-DPREFIX=...] -P grv_hw.cmake
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
if(NOT DEFINED CTIL OR NOT DEFINED CC OR NOT DEFINED RT OR NOT DEFINED GEN_INPUT OR NOT DEFINED INPUT OR NOT DEFINED OUT)
    message(FATAL_ERROR "grv_hw.cmake requires CTIL, CC, RT, GEN_INPUT, INPUT, OUT")
endif()
set(_ctil_opts ${CTIL_OPTS})
set(_gen_opts ${CTIL_GEN_OPTS})
include(${CMAKE_CURRENT_LIST_DIR}/../../prefix.cmake)
file(MAKE_DIRECTORY "${OUT}")
separate_arguments(GEN_INPUT)
separate_arguments(INPUT)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${_gen_opts} ${GEN_INPUT}
        OUTPUT_FILE ${OUT}/kernels.lisp ERROR_VARIABLE gen_err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "grv_hw_gen failed (${rc}): ${gen_err}")
endif()
execute_process(COMMAND ${CTIL} --emit ${OUT}/d3dkmt_grv_hw.c ${ctil_cache_args} ${ctil_prefix} -R ${host_res},d3dkmt,d3dkmt_nv ${INPUT} ${OUT}/kernels.lisp ${RUNNER}
        RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit grv_hw.c failed (${rc})")
endif()
xspe_cc_build(${OUT}/d3dkmt_grv_hw${host_exe}
    FLAGS -std=c99 -O2 -Wall -Wextra -Werror ${cc_prefix} ${host_inc} -I${RT}/d3dkmt -I${RT}/d3dkmt_nv
        -I${RT}/window -Wno-unused-variable -Wno-unused-label -Wno-unused-parameter -Wno-unused-function
        -Wno-unused-but-set-variable
    SOURCES ${RT}/d3dkmt/d3dkmt.c ${RT}/d3dkmt_nv/d3dkmt_nv.c ${host_src} ${OUT}/d3dkmt_grv_hw.c
    LINK ${host_libs})
execute_process(COMMAND ${OUT}/d3dkmt_grv_hw${host_exe} OUTPUT_VARIABLE run_out ERROR_VARIABLE run_err RESULT_VARIABLE rc)
message(STATUS "${run_out}")
if(NOT rc EQUAL 0 OR "${run_out}" MATCHES "d3dkmt_nv_grv_hw: FAIL")
    message(FATAL_ERROR "d3dkmt_grv_hw failed (${rc}): ${run_out} ${run_err}")
endif()
if(NOT "${run_out}" MATCHES "SKIP: " AND NOT "${run_out}" MATCHES "d3dkmt_nv_grv_hw: PASS")
    message(FATAL_ERROR "d3dkmt_grv_hw unexpected output: ${run_out} ${run_err}")
endif()
