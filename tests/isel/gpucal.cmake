# SPDX-License-Identifier: GPL-3.0-or-later
# A calibration of ctil's GPU plans (docs/ctil.md, "GPU kernels"): this machine's GPU slots as gpudisp.c's probes
# measure them (ctil --gpu-calibrate OUT), then the kernels of tests/isel/gpukern.lisp's searches, each run on the
# GPU, their own times appended to OUT (gpukern_run.c --calibrate): what ctil --gpu-cal OUT plans from. Run it on a
# quiet machine (lock.sh measure): the measures are kept as they are.
# cmake -DCTIL=<ctil> -DOUT=<file> -DWORK=<dir> "-DINPUT=<the kit's files>" -DRUNNER=<gpukern_run.c> -DBTIL=<dir>
#       -DRT=<dir> -DPLATRES=<dir> -DVKRES=<dir> -DVKINC=<dir> -DVKLIB=<lib> ["-DSTEP_INPUT=<files>"] [-DCHECK=1]
#       -P gpucal.cmake
# STEP_INPUT: the files tests/isel/gpucal_step.lisp needs (the x86-64 host's isel), to price an effort step
# CHECK (the test isel_gpucal): OUT has the kernels of the searches and the step's price, and two lowerings of the
# kit from it are the same C, its plans priced by the kernels' measures.
cmake_minimum_required(VERSION 3.28)
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
file(REMOVE_RECURSE ${WORK})
file(MAKE_DIRECTORY ${WORK})

execute_process(COMMAND ${CTIL} --gpu-calibrate ${OUT} OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --gpu-calibrate ${OUT} failed (${rc}): ${out}${err}")
endif()
# an effort step's price (core's EFFORT-CHECK): the cover's searches of tests/isel/gpucal_step.lisp, over their time
if(STEP_INPUT)
    execute_process(COMMAND ${CTIL} --eval ${STEP_INPUT} ${CMAKE_CURRENT_LIST_DIR}/gpucal_step.lisp
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
    string(REGEX MATCH "step [0-9]+" step "${out}")
    if(NOT rc EQUAL 0 OR NOT step)
        message(FATAL_ERROR "gpucal: the effort step's price failed (${rc}): ${out}${err}")
    endif()
    string(REGEX MATCH "# [^\n]*" note "${out}")
    file(APPEND ${OUT} "# an effort step's price (tests/isel/gpucal_step.lisp: ${note})\n${step}\n")
    message("gpucal: ${step} fs (${note})")
endif()
file(STRINGS ${OUT} slots REGEX "^slot ")
if(NOT slots)
    message("SKIP: no GPU slot to calibrate (${OUT} has the CPU's probe alone)")
    return()
endif()
list(LENGTH slots nslots)
message("gpucal: ${nslots} slot(s) in ${OUT}")

# the kit with every kernel the lowering takes on the GPU, from OUT's slots
execute_process(COMMAND ${CTIL} --gpu-cal ${OUT} --recognise --independent gpu --emit ${WORK}/kernels.c ${INPUT}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "gpucal: ctil --gpu-cal --emit failed (${rc}): ${out}${err}")
endif()
set(exe ${WORK}/gpukern_run)
set(link_libs ${VKLIB} -lm)
if(NOT WIN32)
    list(APPEND link_libs -ldl -lpthread)
else()
    set(exe ${WORK}/gpukern_run.exe)
endif()
xspe_cc_build(${exe}
    FLAGS -std=gnu99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-parameter
          -Wno-unused-variable -Wno-unused-label -Wno-unused-function -Wno-unused-but-set-variable
          -DCTIL_HAVE_VULKAN_H=1
          -I${WORK} -I${VKINC} -I${BTIL} -I${RT} -I${PLATRES} -I${VKRES}
    SOURCES ${RUNNER} ${BTIL}/gpudisp.c
    LINK ${link_libs})
execute_process(COMMAND ${exe} --calibrate ${OUT} OUTPUT_VARIABLE run_out ERROR_VARIABLE run_err RESULT_VARIABLE run_rc)
message("${run_out}${run_err}")
if(run_out MATCHES "SKIP: ")
    return()
endif()
if(NOT run_rc EQUAL 0)
    message(FATAL_ERROR "gpucal: gpukern_run --calibrate failed (${run_rc}): ${run_out}${run_err}")
endif()
if(NOT CHECK)
    return()
endif()

# the test: kernels measured, and the plans of OUT the same each time, priced by them
file(STRINGS ${OUT} kernels REGEX "^kernel ")
if(NOT kernels)
    message(FATAL_ERROR "gpucal: ${OUT} has no kernel line after gpukern_run --calibrate")
endif()
file(STRINGS ${OUT} steps REGEX "^step [0-9]+$")
if(STEP_INPUT AND NOT steps)
    message(FATAL_ERROR "gpucal: ${OUT} has no step line")
endif()
foreach(n 1 2)
    execute_process(COMMAND ${CTIL} --gpu-cal ${OUT} --recognise --plan-debug --emit ${WORK}/priced${n}.c ${INPUT}
        OUTPUT_VARIABLE out ERROR_VARIABLE err${n} RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "gpucal: ctil --gpu-cal --plan-debug --emit failed (${rc}): ${out}${err${n}}")
    endif()
endforeach()
execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${WORK}/priced1.c ${WORK}/priced2.c RESULT_VARIABLE same)
if(NOT same EQUAL 0)
    message(FATAL_ERROR "gpucal: two lowerings from ${OUT} differ (${WORK}/priced1.c, priced2.c)")
endif()
string(REGEX MATCH "ctil: plan STKC-SEARCH:[^\n]*" stoke "${err1}")
message("${stoke}")
if(NOT stoke MATCHES "the kernel's measures")
    message(FATAL_ERROR "gpucal: STOKE's chains are not priced by their kernel's measures: ${stoke}")
endif()
