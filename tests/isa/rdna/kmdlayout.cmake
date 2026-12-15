# SPDX-License-Identifier: GPL-3.0-or-later
# Checks src/isa/rdna/kmd.lisp's structs, ioctl numbers and constants against system <drm/amdgpu_drm.h>.
# cmake -DCTIL=... -DCC=... "-DINPUT=..." -DOUT=dir -P kmdlayout.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
if(NOT EXISTS /usr/include/drm/amdgpu_drm.h)
    message("SKIP: /usr/include/drm/amdgpu_drm.h is not installed")
    return()
endif()
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --eval ${INPUT} OUTPUT_FILE ${OUT}/kmdlayout.c ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${CC} -std=gnu11 -Wall -Wextra -Werror ${OUT}/kmdlayout.c -o ${OUT}/kmdlayout
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling amdgpu kmdlayout checks failed: ${err}")
endif()
execute_process(COMMAND ${OUT}/kmdlayout OUTPUT_VARIABLE out RESULT_VARIABLE rc)
message(STATUS "${out}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "src/isa/rdna/kmd.lisp differs from <drm/amdgpu_drm.h>:\n${out}")
endif()
