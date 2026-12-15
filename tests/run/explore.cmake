# SPDX-License-Identifier: GPL-3.0-or-later
# --explore (src/run/explore.lisp, docs/run.md "Explore"): the kit run on
# PROGRAM, a program of the machine's main CPU, writes the host code its
# recompiler makes; that output is compared with EXPECTED
# (tests/goldcmp.cmake; -DACCEPT=ON writes it). The 64-bit values a block
# holds (the interpreter's entries, the link cells: host addresses that move
# from run to run) become <addr>. Then a line the kit does not take is
# refused with FILE:LINE on stderr and exit 1, and a FILE that does not open
# is refused with its name.
# cmake -DKIT=<kit> -DPROGRAM=<file.s> -DEXPECTED=<golden> -DOUT=<dir> -P explore.cmake
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../goldcmp.cmake)
file(MAKE_DIRECTORY ${OUT})
set(failed "")

execute_process(COMMAND ${KIT} --explore ${PROGRAM}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 120)
if(NOT rc EQUAL 0 OR NOT err STREQUAL "")
    string(APPEND failed "\n  --explore ${PROGRAM}: exit ${rc} (wanted 0), stderr [${err}]")
endif()
# a host address: the 64-bit immediate of a mov (the interpreter's entry a
# block calls, a link cell), 6 to 12 hexadecimal digits (a guest address of
# the program is 5, a guest constant such as 0xFFFFFFFFDFFFFFFF 16), its bytes
# and its text; a mask of low ones (0x7FFFFFFFFF) is kept. Twice: a match
# takes the newline after it, which the next line's match starts with
string(REGEX REPLACE "(, 0x[137]?FFFFF+)\n" "\\1<ones>\n" out "${out}")
foreach(pass 1 2)
    string(REGEX REPLACE "\n([0-9A-F]+): (4[89] B[89A-F])( [0-9A-F][0-9A-F])+ +mov ([a-z0-9]+), 0x[0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F][0-9A-F]?[0-9A-F]?[0-9A-F]?[0-9A-F]?[0-9A-F]?[0-9A-F]?\n"
        "\n\\1: \\2 <imm64>  mov \\4, <addr>\n" out "${out}")
endforeach()
string(REPLACE "<ones>" "" out "${out}")
string(REGEX REPLACE "\\.quad 0x[0-9A-F]+" ".quad <quad>" out "${out}")

# a line it does not take: FILE:LINE on stderr, exit 1, nothing on stdout
file(WRITE ${OUT}/bad.s "\t.word 0x0\n\tnosuchmnemonic r1, r2\n")
execute_process(COMMAND ${KIT} --explore ${OUT}/bad.s
    OUTPUT_VARIABLE bout ERROR_VARIABLE berr RESULT_VARIABLE brc TIMEOUT 60)
if(NOT brc EQUAL 1 OR NOT bout STREQUAL "" OR NOT berr MATCHES "^kit: ${OUT}/bad.s:2: ")
    string(APPEND failed "\n  bad.s: exit ${brc} (wanted 1), stdout [${bout}] (wanted none), stderr [${berr}]")
endif()
string(REPLACE "${OUT}/" "<out>/" berr "${berr}")
# a file that does not open
execute_process(COMMAND ${KIT} --explore ${OUT}/no-such.s
    OUTPUT_VARIABLE nout ERROR_VARIABLE nerr RESULT_VARIABLE nrc TIMEOUT 60)
if(NOT nrc EQUAL 1 OR NOT nout STREQUAL "" OR NOT nerr MATCHES "no-such[.]s")
    string(APPEND failed "\n  no-such.s: exit ${nrc} (wanted 1), stdout [${nout}] (wanted none), stderr [${nerr}]")
endif()
string(REPLACE "${OUT}/" "<out>/" nerr "${nerr}")

if(failed)
    message(FATAL_ERROR "kit --explore:${failed}")
endif()
golden_check("${out}; refused:\n${berr}${nerr}" "${EXPECTED}")
