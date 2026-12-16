# SPDX-License-Identifier: GPL-3.0-or-later
# grv's SPIR-V back end (src/isel/grvspv.lisp) end to end: tests/isel/grvspv.lisp's graphs compiled with the plans
# file PLANS (cmake/grvspv.lisp's, one of INPUT), its listing and PLANS' header (the kinds of no plan) compared with
# the golden file EXPECTED, every module validated by spirv-val (Vulkan 1.2: float controls), then, with -DRUNNER
# (and CC, VKINC, VKLIB), gpurun.c runs each module on the Vulkan device against grvrun.lisp's reference, bit for
# bit. Prints "SKIP: ..." without a device.
# cmake -DCTIL=... -DVAL=<spirv-val> -DPLANS=file "-DINPUT=files" -DOUT=dir [-DEXPECTED=... [-DACCEPT=ON]]
#       [-DRUNNER=gpurun.c -DCC=... -DVKINC=... -DVKLIB=...] -P grvspv.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../goldcmp.cmake)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
file(WRITE ${OUT}/dir.lisp "(defvar isel::*grvspv-dir* \"${OUT}\")\n")
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} ${OUT}/dir.lisp ${test}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${out}${err}")
endif()
# the plans file's header (its refused kinds) first, then the graphs
file(STRINGS ${PLANS} head REGEX "^;;;; (grv.lisp's|no plan)")
list(JOIN head "\n" head)
if(EXPECTED)
    golden_check("${head}\n${out}" ${EXPECTED})
else()
    message("${head}\n${out}")
endif()
if(VAL)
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
else()
    message("spirv-val not found: modules not validated")
endif()
if(NOT RUNNER)
    return()
endif()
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
    message(FATAL_ERROR "the GPU and grvrun.lisp differ")
endif()
