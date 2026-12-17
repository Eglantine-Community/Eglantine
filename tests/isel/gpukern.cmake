# SPDX-License-Identifier: GPL-3.0-or-later
# The engines' own loops as GPU kernels (tools/btil/src/kern.inc): a kit of holecore's and stokecore's functions
# (tests/isel/gpukern.lisp) lowered with --recognise, each loop plancore may plan on the GPU planned there
# (--independent gpu), the kernels' bodies their calls inlined; gpukern_run.c runs each search on the CPU and on
# the GPU and compares the answers bit for bit.
cmake_minimum_required(VERSION 3.28)
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})

execute_process(COMMAND ${CTIL} --gpu-plan --recognise --independent gpu --plan-debug --emit ${OUT}/kernels.c
        ${ctil_cache_args} ${INPUT}
    OUTPUT_VARIABLE ctil_out ERROR_VARIABLE ctil_err RESULT_VARIABLE rc)
file(WRITE ${OUT}/ctil.err "${ctil_err}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "gpukern ctil --emit failed (${rc}): ${ctil_out}${ctil_err}")
endif()
string(REGEX MATCHALL "ctil: plan [^\n]*" plans "${ctil_err}")
foreach(p ${plans})
    if(p MATCHES "^ctil: plan (GK_RUN|GK_TRAP|HLK-HOLES|STKC-SEARCH):")
        message("${p}")
    endif()
endforeach()
string(REGEX MATCHALL "ctil: GPU refused[^\n]*" refusals "${ctil_err}")
foreach(r ${refusals})
    message("${r}")
endforeach()
if(ctil_err MATCHES "SKIP: " OR NOT ctil_err MATCHES "ctil: plan ")
    message("SKIP: no calibrated GPU to plan on")
    return()
endif()
foreach(loop GK_RUN GK_TRAP HLK-HOLES STKC-SEARCH)
    if(NOT ctil_err MATCHES "ctil: plan ${loop}:[0-9]+ [^:\n]*: gpu")
        message(FATAL_ERROR "${loop}'s loop is not planned on the GPU (see ${OUT}/ctil.err)")
    endif()
endforeach()

set(exe ${OUT}/gpukern_run)
set(link_libs ${VKLIB} -lm)
if(NOT WIN32)
    list(APPEND link_libs -ldl -lpthread)
else()
    set(exe ${OUT}/gpukern_run.exe)
endif()
xspe_cc_build(${exe}
    FLAGS -std=gnu99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-parameter
          -Wno-unused-variable -Wno-unused-label -Wno-unused-function -Wno-unused-but-set-variable
          -DCTIL_HAVE_VULKAN_H=1
          -I${OUT} -I${VKINC} -I${BTIL} -I${RT} -I${PLATRES} -I${VKRES}
    SOURCES ${RUNNER} ${BTIL}/gpudisp.c
    LINK ${link_libs})

execute_process(COMMAND ${exe} OUTPUT_VARIABLE run_out ERROR_VARIABLE run_err RESULT_VARIABLE run_rc)
message("${run_out}${run_err}")
if(run_out MATCHES "SKIP: ")
    return()
endif()
if(NOT run_rc EQUAL 0)
    message(FATAL_ERROR "gpukern_run failed (${run_rc}): ${run_out}${run_err}")
endif()
