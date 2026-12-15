# SPDX-License-Identifier: GPL-3.0-or-later
# xcc -k on a file of N lines, each with a name out of a macro (as ctil's C
# for a kit is): the preprocessor stays linear in the file. Once each such
# name looked for its line from the file's start, whether or not it was
# __LINE__: 132 s for 200,000 lines, where it now takes under one.
# cmake -DXCC=... -DOUT=DIR -DN=LINES -DLIMIT=SECONDS -P lines.cmake
cmake_minimum_required(VERSION 3.28)
string(REPEAT "ONE(1),\n" ${N} body)
set(src ${OUT}/xcc_lines.c)
file(WRITE ${src} "enum { Z = 0 };\n#define ONE(x) ((x) + Z)\nconst int t[] = {\n${body}0};\n")
execute_process(COMMAND ${XCC} -k --bitcode ${src}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT ${LIMIT})
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "xcc -k on ${N} lines of names out of a macro: ${rc} (the limit is ${LIMIT} s)\n${out}${err}")
endif()
if(NOT "${out}${err}" STREQUAL "0 of 0 functions lowered, 0 names undefined\n")
    message(FATAL_ERROR "xcc -k on ${N} lines said:\n${out}${err}")
endif()
