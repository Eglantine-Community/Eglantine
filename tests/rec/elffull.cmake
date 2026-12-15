# SPDX-License-Identifier: GPL-3.0-or-later
# src/rec/elfout.lisp past a room (tests/rec/elffull.lisp, lowered to C and run): exactly the one line EXPECTED on
# stderr, nothing on stdout, and exit status 2; a writer that said it once a byte, or wrote an object, fails.
# cmake -DCTIL=... -DPREFIX=... -DCC=... -DRT=... -DOUT=dir "-DINPUT=a.lisp;..." -DEXPECTED=f.out -P elffull.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../prefix.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../goldcmp.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --emit ${OUT}/elffull.c ${ctil_prefix} ${INPUT} ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
execute_process(COMMAND ${CC} -std=c99 -O2 -w ${cc_prefix} -I${RT}/common -I${RT}/unix ${OUT}/elffull.c
        ${RT}/unix/unix.c ${RT}/unix/media.c ${RT}/unix/oss.c -lm -pthread -o ${OUT}/elffull
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the generated C failed (${rc}): ${err}${out}")
endif()
execute_process(COMMAND ${OUT}/elffull OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
if(NOT rc EQUAL 2)
    message(FATAL_ERROR "the writer ended with ${rc}, not 2; stderr:\n${err}")
endif()
string(LENGTH "${out}" nout)
if(NOT nout EQUAL 0)
    message(FATAL_ERROR "the writer wrote ${nout} bytes on stdout: an object it should have refused")
endif()
golden_check("${err}" "${EXPECTED}")
