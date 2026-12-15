# SPDX-License-Identifier: GPL-3.0-or-later
# src/rec/elfout.lisp's object linked by the system's linker: tests/rec/elfout.lisp lowered to C and run
# writes an object to stdout, the build's C compiler links it with tests/rec/elfdrv.c (-no-pie: .text holds
# an absolute relocation), and what the driver prints is compared with EXPECTED.
# cmake -DCTIL=... -DPREFIX=... -DCC=... -DRT=... -DOUT=dir "-DINPUT=a.lisp;..." -DDRIVER=elfdrv.c
#       -DEXPECTED=f.out -P elfout.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../prefix.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../goldcmp.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --emit ${OUT}/elfout.c ${ctil_prefix} ${INPUT} ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
execute_process(COMMAND ${CC} -std=c99 -O2 -w ${cc_prefix} -I${RT}/common -I${RT}/unix ${OUT}/elfout.c
        ${RT}/unix/unix.c ${RT}/unix/media.c ${RT}/unix/oss.c -lm -pthread -o ${OUT}/elfout
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the generated C failed (${rc}): ${err}${out}")
endif()
execute_process(COMMAND ${OUT}/elfout OUTPUT_FILE ${OUT}/elfout.o ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the writer failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${CC} -no-pie ${DRIVER} ${OUT}/elfout.o -o ${OUT}/elfdrv
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "linking the object failed (${rc}): ${err}${out}")
endif()
execute_process(COMMAND ${OUT}/elfdrv OUTPUT_VARIABLE got ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the driver failed (${rc}): ${err}")
endif()
golden_check("${got}" "${EXPECTED}")
