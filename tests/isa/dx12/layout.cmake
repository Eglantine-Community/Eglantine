# SPDX-License-Identifier: GPL-3.0-or-later
# Lisp layout of every Direct3D 12 struct against cc and real <directx/d3d12.h>.
#   cmake -DCTIL=... -DCC=... -DDXINC=<dir with directx/d3d12.h> -DINPUT="files" -DOUT=dir -P layout.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
file(MAKE_DIRECTORY "${OUT}")
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT}
    OUTPUT_FILE "${OUT}/layout.c" ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()

set(dx_inc_flags "-I${DXINC}")
if(NOT WIN32 AND EXISTS "${DXINC}/wsl/stubs")
    list(APPEND dx_inc_flags "-I${DXINC}/wsl/stubs")
endif()

xspe_cc_build("${OUT}/layout"
    FLAGS -std=c11 -Wall -Wextra -Werror ${dx_inc_flags}
    SOURCES "${OUT}/layout.c")
execute_process(COMMAND "${OUT}/layout" OUTPUT_VARIABLE out RESULT_VARIABLE rc)
message(STATUS "${out}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "Direct3D 12 Lisp layouts differ from C compiler:\n${out}")
endif()
