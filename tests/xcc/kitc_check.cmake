# SPDX-License-Identifier: GPL-3.0-or-later
# xcc -k on the C that ctil wrote for this tree's kit (kit.c), with the kit's
# include directories and definitions: every function lowers, or the test
# fails with what xcc refused. Twice: as the bitcode's own program, then with
# --native, as an ahead-of-time kit is built (tools/cbcaot), where a name no
# file defines is the host's and has refusals of its own (a host thread's own
# object, a struct in or out). The names no file defines (the resolute's
# functions and objects, and the C library's) are said, one a line, for the
# host's carve-out.
# cmake -DXCC=... -DKITC=kit.c -DINC="dir|dir|..." [-DDEFS="NAME=VALUE|..."] -DLIMIT=SECONDS -P kitc_check.cmake
cmake_minimum_required(VERSION 3.28)
string(REPLACE "|" ";" dirs "${INC}")
string(REPLACE "|" ";" defs "${DEFS}")
set(args)
foreach(d ${defs})
    list(APPEND args -D ${d})
endforeach()
foreach(d ${dirs})
    list(APPEND args -I ${d})
endforeach()
foreach(mode plain native)
    set(how)
    if(mode STREQUAL "native")
        set(how --native)
    endif()
    execute_process(COMMAND ${XCC} -k --bitcode ${how} ${args} ${KITC}
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT ${LIMIT})
    string(REGEX MATCH "([0-9]+) of ([0-9]+) functions lowered, ([0-9]+) names undefined\n?$" sum "${err}")
    if(NOT sum)
        message(FATAL_ERROR "xcc -k ${how} stopped on ${KITC} (${rc}, the limit is ${LIMIT} s):\n${out}${err}")
    endif()
    if(NOT CMAKE_MATCH_1 EQUAL CMAKE_MATCH_2 OR err MATCHES "not lowered")
        message(FATAL_ERROR "xcc -k ${how} lowers ${CMAKE_MATCH_1} of the ${CMAKE_MATCH_2} functions of "
            "${KITC}:\n${err}")
    endif()
    message("xcc -k ${how}:\n${err}")
endforeach()
