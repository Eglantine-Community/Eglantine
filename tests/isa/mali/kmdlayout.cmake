# SPDX-License-Identifier: GPL-3.0-or-later
# kmd.lisp's structs, numbers and constants against the uapi headers: kmdlayout.lisp (run by ctil) writes a C
# program that checks sizeof, offsetof and the macros' values, the request numbers of this host's OS.
# cmake -DCTIL=... -DCC=... -DDRMINC=<Mesa's include/drm-uapi> -DINPUT="files" -DOUT=dir -P kmdlayout.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --eval ${INPUT} OUTPUT_FILE ${OUT}/kmdlayout.c ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${CC} -std=gnu11 -Wall -Wextra -Werror -I${DRMINC} ${OUT}/kmdlayout.c -o ${OUT}/kmdlayout
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the layout checks failed: ${err}")
endif()
execute_process(COMMAND ${OUT}/kmdlayout OUTPUT_VARIABLE out RESULT_VARIABLE rc)
message(STATUS "${out}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "kmd.lisp's layouts or numbers differ from the headers':\n${out}")
endif()
