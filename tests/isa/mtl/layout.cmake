# SPDX-License-Identifier: GPL-3.0-or-later
# Lisp layout of every Metal C value struct against Clang Objective-C and <Metal/Metal.h>.
#   cmake -DCTIL=... -DCC=... -DINPUT="files" -DOUT=dir -P layout.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
file(MAKE_DIRECTORY "${OUT}")
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT}
    OUTPUT_FILE "${OUT}/layout.m" ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
xspe_cc_build("${OUT}/layout"
    FLAGS -x objective-c -fno-objc-arc -std=gnu11 -Wall -Wextra -Werror
    SOURCES "${OUT}/layout.m"
    LINK -framework Metal -framework Foundation)
execute_process(COMMAND "${OUT}/layout" OUTPUT_VARIABLE out RESULT_VARIABLE rc)
message(STATUS "${out}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "Metal Lisp layouts differ from Objective-C compiler:\n${out}")
endif()
