# SPDX-License-Identifier: GPL-3.0-or-later
# ctil --emit of the same files with no collection forced and with one every N allocations (ctil --gc-stress, each
# N of STRESS): the same C, byte for byte. The evaluator expands a form again once a collection has cleared its
# expansions, so the collections set how many gensyms it draws before the lowering; no C name may follow them.
# cmake -DCTIL=... -DOUT=<dir> -DINPUT="a.lisp;b.lisp" -DSTRESS="n;m" -P gcnames.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/caches.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --emit ${OUT}/gcnames.c ${ctil_cache_args} ${INPUT} ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
foreach(n ${STRESS})
    execute_process(COMMAND ${CTIL} --gc-stress ${n} --emit ${OUT}/gcnames-${n}.c ${ctil_cache_args} ${INPUT}
        ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "ctil --gc-stress ${n} --emit failed: ${err}")
    endif()
    execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/gcnames.c ${OUT}/gcnames-${n}.c RESULT_VARIABLE same)
    if(NOT same EQUAL 0)
        message(FATAL_ERROR "the C differs with a collection every ${n} allocations: diff ${OUT}/gcnames.c ${OUT}/gcnames-${n}.c")
    endif()
    file(SIZE ${OUT}/gcnames.c size)
    message("a collection every ${n} allocations: the same C, ${size} bytes")
endforeach()
