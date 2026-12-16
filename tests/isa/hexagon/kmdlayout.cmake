# SPDX-License-Identifier: GPL-3.0-or-later
# Checks src/isa/hexagon/kmd.lisp's structs, ioctl numbers and constants against system <misc/fastrpc.h>.
# cmake -DCTIL=... -DCC=... "-DINPUT=..." -DOUT=dir -P kmdlayout.cmake
cmake_minimum_required(VERSION 3.28)
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
if(NOT EXISTS /usr/include/misc/fastrpc.h)
    message("SKIP: /usr/include/misc/fastrpc.h is not installed")
    return()
endif()
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} OUTPUT_FILE ${OUT}/kmdlayout.c ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
xspe_cc_build(${OUT}/kmdlayout
    FLAGS -std=gnu11 -Wall -Wextra -Werror
    SOURCES ${OUT}/kmdlayout.c)
execute_process(COMMAND ${OUT}/kmdlayout OUTPUT_VARIABLE out RESULT_VARIABLE rc)
message(STATUS "${out}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "src/isa/hexagon/kmd.lisp differs from <misc/fastrpc.h>:\n${out}")
endif()
