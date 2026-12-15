# SPDX-License-Identifier: GPL-3.0-or-later
# xcc's folding in its listing (tools/xcc/lower.c, addr_off and gen): fold_list.c's loads and stores take a
# constant index or a member's offset as their own, a constant expression is one li, and a mask of the low
# bits is a zero-extension.
# cmake -DXCC=... -DSRC=<tests/xcc> -P fold.cmake
cmake_minimum_required(VERSION 3.28)
execute_process(COMMAND ${XCC} --bitcode ${SRC}/fold_list.c OUTPUT_VARIABLE out ERROR_VARIABLE err
    RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "xcc --bitcode fold_list.c ended with ${rc}:\n${err}")
endif()
set(bad)
# each function's words: from its name's line to the next name's
foreach(case "back|ld64 r[0-9]+, -8\\(r[0-9]+\\)" "far|ld32 r[0-9]+, 32000\\(r[0-9]+\\)"
        "put|st16 r[0-9]+, -6\\(r[0-9]+\\)" "low|zext32 " "low8|zext8 ")
    string(REPLACE "|" ";" c "${case}")
    list(GET c 0 fn)
    list(GET c 1 want)
    string(REGEX MATCH "\n${fn}:\n[^:]*" body "\n${out}")
    if(NOT body MATCHES "${want}")
        string(APPEND bad "${fn} has no word like '${want}':\n${body}\n")
    endif()
endforeach()
foreach(fn low low8)
    string(REGEX MATCH "\n${fn}:\n[^:]*" body "\n${out}")
    if(body MATCHES " and(32|64) ")
        string(APPEND bad "${fn} still masks with an and:\n${body}\n")
    endif()
endforeach()
string(REGEX MATCH "\nminus_one:\n[^:]*" body "\n${out}")
string(REGEX MATCHALL " (li|lih|sub(32|64)) " words "${body}")
list(LENGTH words n)
if(NOT n EQUAL 1)
    string(APPEND bad "minus_one works -1 out in ${n} words, not one li:\n${body}\n")
endif()
if(bad)
    message(FATAL_ERROR "${bad}")
endif()
