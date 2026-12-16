# SPDX-License-Identifier: GPL-3.0-or-later
# the request numbers in Linux's encoding as the unix resolute hands them to this OS (tools/ctil/resolute/unix/
# devioc.h): devioc.lisp (run by ctil) writes a C program that checks kmd.lisp's requests, one of no argument and
# the BSDs' size bound against this OS's own ioctl macros (sys/ioctl.h, sys/ioccom.h off Linux).
# cmake -DCTIL=... -DCC=... -DRT=<tools/ctil/resolute> -DINPUT="files" -DOUT=dir -P devioc.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} OUTPUT_FILE ${OUT}/devioc.c ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
xspe_cc_build(${OUT}/devioc
    FLAGS -std=gnu11 -Wall -Wextra -Werror -I${RT}/unix
    SOURCES ${OUT}/devioc.c)
execute_process(COMMAND ${OUT}/devioc OUTPUT_VARIABLE out RESULT_VARIABLE rc)
message(STATUS "${out}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the resolute's request numbers differ from this OS's:\n${out}")
endif()
