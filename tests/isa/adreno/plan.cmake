# SPDX-License-Identifier: GPL-3.0-or-later
# The stream isel's search plans (planstream.lisp, through ctil) as an .rd file (mkrd), decoded by Mesa's cffdump,
# its decode as mesa-* forms (mesalog) for mesa.lisp: the test that requires this one judges it.
# cmake -DCTIL=... "-DINPUT=files" -DMKRD=... -DCFFDUMP=... -DMESALOG=... -DOUT=<data.lisp> -P plan.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} OUTPUT_FILE ${OUT}.words ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --eval planstream.lisp failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${MKRD} ${OUT}.rd INPUT_FILE ${OUT}.words RESULT_VARIABLE rc ERROR_VARIABLE err)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "mkrd failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${CFFDUMP} --no-color --no-pager ${OUT}.rd OUTPUT_FILE ${OUT}.log RESULT_VARIABLE rc ERROR_VARIABLE err)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "cffdump failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${MESALOG} ${OUT} ${OUT}.log RESULT_VARIABLE rc ERROR_VARIABLE err)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "mesalog failed (${rc}): ${err}")
endif()
