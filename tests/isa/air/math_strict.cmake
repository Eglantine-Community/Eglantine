# SPDX-License-Identifier: GPL-3.0-or-later
# Emit strict-IEEE f32 and f16 AIR compute modules and verify exact NaN, Inf,
# signed zero, non-contracted a*b+c, and denormal behavior on Apple GPU hardware.
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
file(MAKE_DIRECTORY ${OUT})
file(WRITE ${OUT}/set-outdir.lisp "(setf (symbol-value (quote isa.air::*air-math-out-dir*)) \"${OUT}\")\n")

execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${LISP} ${OUT}/set-outdir.lisp ${GEN}
    OUTPUT_VARIABLE gen_out ERROR_VARIABLE gen_err RESULT_VARIABLE gen_rc)
if(NOT gen_rc EQUAL 0)
    message(FATAL_ERROR "air math_strict gen failed (${gen_rc}): ${gen_err}\n${gen_out}")
endif()

execute_process(COMMAND ${CC} -fno-objc-arc -Wall -Wextra -Werror
        ${TESTSRC} -framework Metal -framework Foundation -o ${OUT}/math_strict
    ERROR_VARIABLE cc_err RESULT_VARIABLE cc_rc)
if(NOT cc_rc EQUAL 0)
    message(FATAL_ERROR "math_strict compile failed: ${cc_err}")
endif()

execute_process(COMMAND ${CMAKE_COMMAND} -E env
        MTL_DEBUG_LAYER=1
        MTL_DEBUG_LAYER_ERROR_MODE=assert
        MTL_DEBUG_LAYER_WARNING_MODE=assert
        ${OUT}/math_strict ${OUT}
    OUTPUT_VARIABLE run_out ERROR_VARIABLE run_err RESULT_VARIABLE run_rc)
if(NOT run_rc EQUAL 0 OR NOT run_out MATCHES "air_math_strict ok")
    message(FATAL_ERROR "math_strict failed (${run_rc}): ${run_out}\n${run_err}")
endif()
