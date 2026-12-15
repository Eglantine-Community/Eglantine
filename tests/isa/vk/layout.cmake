# SPDX-License-Identifier: GPL-3.0-or-later
# The Lisp layout of every Vulkan struct against cc and the real vulkan.h:
# tests/isa/vk/layout.lisp (run by ctil) writes a C program that checks
# sizeof, _Alignof and offsetof.
# cmake -DCTIL=... -DCC=... -DVKINC=<dir with vulkan/vulkan.h> -DINPUT="files" -DOUT=dir -P layout.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --eval ${INPUT}
    OUTPUT_FILE ${OUT}/layout.c ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${CC} -std=c11 -Wall -Wextra -Werror -I${VKINC} ${OUT}/layout.c -o ${OUT}/layout
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the layout checks failed: ${err}")
endif()
execute_process(COMMAND ${OUT}/layout OUTPUT_VARIABLE out RESULT_VARIABLE rc)
message(STATUS "${out}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "Lisp layouts differ from the C compiler's:\n${out}")
endif()
