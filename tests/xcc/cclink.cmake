# SPDX-License-Identifier: GPL-3.0-or-later
# The link of xcc (tools/xcc/README.md, "The link"): hello.c and xcc's C
# library, one program, to an image in the native memory mode with no call
# of the host, which xcc gives to cbcaot --exec. STUB stands for that cbcaot
# (L1 is not there yet): it copies the image to the output, and the test reads
# its head. Also: the objects of xcc -c link to the same bytes; without a
# cbcaot, with -nostdlib, with --native and when cbcaot fails, the link is
# refused by name.
# cmake -DXCC=... -DSTUB=<tests/xcc/cbcstub.sh> -DSRC=<the source tree> -DOUT=<a directory> -P cclink.cmake
cmake_minimum_required(VERSION 3.28)
set(t ${SRC}/tests/xcc)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
set(bad)

# the image's head: fourteen little-endian words (tools/xcc/README.md, "The lowering")
function(head file)
    file(READ ${file} h HEX LIMIT 112)
    foreach(k RANGE 13)
        math(EXPR at "${k} * 16")
        string(SUBSTRING "${h}" ${at} 16 w)
        set(w${k} ${w} PARENT_SCOPE)
    endforeach()
endfunction()

execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${XCC} -Wall -Wextra -O2 ${t}/hello.c -o ${OUT}/hello
    ERROR_VARIABLE e RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT EXISTS ${OUT}/hello OR EXISTS ${OUT}/hello.img)
    string(APPEND bad "the link of hello.c gave ${rc}:\n${e}\n")
else()
    head(${OUT}/hello)
    # "CBCEXE04"; the entry __xcc_start; flags 3, the native memory mode with the data on its own page; no host
    # table
    if(NOT w0 STREQUAL "4342434558453034" OR w2 STREQUAL "0000000000000000" OR NOT w4 STREQUAL "0300000000000000"
            OR NOT w9 STREQUAL "0000000000000000" OR NOT w10 STREQUAL "0000000000000000")
        string(APPEND bad "the image of hello.c: magic ${w0}, entry ${w2}, flags ${w4}, host table ${w9} with ${w10} "
            "entries\n")
    endif()
endif()

# the object of -c links to the same bytes as the file
execute_process(COMMAND ${XCC} -c ${t}/hello.c -o ${OUT}/hello.o RESULT_VARIABLE r1)
execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${XCC} ${OUT}/hello.o -o ${OUT}/hello2
    ERROR_VARIABLE e RESULT_VARIABLE r2)
execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/hello ${OUT}/hello2 RESULT_VARIABLE same)
if(NOT r1 EQUAL 0 OR NOT r2 EQUAL 0 OR NOT same EQUAL 0)
    string(APPEND bad "the link of hello.o (${r1}, ${r2}) is not the link of hello.c:\n${e}\n")
endif()

# an archive of xcc's objects (ar's format, AR): the members the program uses, by -L and -l and by its path;
# -lm and -pthread are xcc's C library; -g is said once; the member no file uses is left out, so its call of a name
# no file defines does not stop the link, which the same files given one by one do
if(AR)
    foreach(f ar_main ar_lib ar_none)
        execute_process(COMMAND ${XCC} -c ${t}/${f}.c -o ${OUT}/${f}.o RESULT_VARIABLE rc)
        if(NOT rc EQUAL 0)
            string(APPEND bad "-c ${f}.c gave ${rc}\n")
        endif()
    endforeach()
    # a member's name of more than 15 bytes is in GNU's table of long names
    file(COPY_FILE ${OUT}/ar_lib.o ${OUT}/ar_lib_with_a_long_name.o)
    execute_process(COMMAND ${AR} rc ${OUT}/libxccar.a ${OUT}/ar_none.o ${OUT}/ar_lib_with_a_long_name.o
        RESULT_VARIABLE rc)
    execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${XCC} -g ${OUT}/ar_main.o -L${OUT} -lxccar -lm
        -pthread -o ${OUT}/ar1 ERROR_VARIABLE e1 RESULT_VARIABLE r1)
    execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${XCC} ${OUT}/ar_main.o ${OUT}/libxccar.a
        -o ${OUT}/ar2 ERROR_VARIABLE e2 RESULT_VARIABLE r2)
    execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/ar1 ${OUT}/ar2 RESULT_VARIABLE same)
    if(NOT rc EQUAL 0 OR NOT r1 EQUAL 0 OR NOT r2 EQUAL 0 OR NOT same EQUAL 0
            OR NOT e1 MATCHES "^xcc: [^\n]*ar1 has no debug information: xcc writes no DWARF yet \\(C4\\)[^\n]*\n$")
        string(APPEND bad "the link with libxccar.a (${rc}, ${r1}, ${r2}, the same: ${same}):\n${e1}${e2}\n")
    else()
        file(STRINGS ${OUT}/ar1 names REGEX "ar_value|ar_unused")
        if(NOT names MATCHES "ar_value" OR names MATCHES "ar_unused")
            string(APPEND bad "the image of the link with libxccar.a names: ${names}\n")
        endif()
    endif()
    execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${XCC} ${OUT}/ar_main.o ${OUT}/ar_lib.o
        ${OUT}/ar_none.o -o ${OUT}/ar3 ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(rc EQUAL 0 OR NOT e MATCHES "ar_nobody_defines")
        string(APPEND bad "the link of the same objects one by one gave ${rc}:\n${e}\n")
    endif()
    # an archive whose member is not xcc's, and a -l that no -L directory has
    file(WRITE ${OUT}/native.o "ELF, not an object of xcc")
    execute_process(COMMAND ${AR} rc ${OUT}/libnative.a ${OUT}/native.o RESULT_VARIABLE rc)
    foreach(c
            "${OUT}/ar_main.o;${OUT}/libnative.a|libnative.a(native.o) is not taken: a member that xcc -c did not write"
            "${OUT}/ar_main.o;-L${OUT};-lvulkan|-lvulkan: no libvulkan.a in the -L directories (1)")
        string(REPLACE "|" ";" c "${c}")
        list(GET c -1 want)
        list(REMOVE_AT c -1)
        execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${XCC} ${c} -o ${OUT}/no
            ERROR_VARIABLE e RESULT_VARIABLE rc)
        string(FIND "${e}" "${want}" at)
        if(rc EQUAL 0 OR at EQUAL -1)
            string(APPEND bad "xcc ${c} gave ${rc}, not '${want}':\n${e}\n")
        endif()
    endforeach()
endif()

# ENV|ARGS|WORDS: refused, by a message with WORDS
foreach(c
        "XCC_CBCAOT=${OUT}/none|${t}/hello.c;-o;${OUT}/a|cannot start ${OUT}/none"
        "XCC_CBCAOT=${STUB}|-nostdlib;${t}/hello.c;-o;${OUT}/b|the function malloc, which no file defines"
        "XCC_CBCAOT=${STUB}|--native;${t}/hello.c;-o;${OUT}/c|the link takes xcc's own C library"
        "CBCSTUB_FAIL=5|${t}/hello.c;-o;${OUT}/d|ended with 5: the image stays")
    string(REPLACE "|" ";" c "${c}")
    list(GET c 0 env)
    list(GET c -1 want)
    list(REMOVE_AT c 0 -1)
    execute_process(COMMAND ${CMAKE_COMMAND} -E env XCC_CBCAOT=${STUB} ${env} ${XCC} ${c} ERROR_VARIABLE e RESULT_VARIABLE rc)
    string(FIND "${e}" "${want}" at)
    if(rc EQUAL 0 OR at EQUAL -1)
        string(APPEND bad "xcc ${c} (${env}) gave ${rc}, not '${want}':\n${e}\n")
    endif()
endforeach()
if(NOT EXISTS ${OUT}/d.img)
    string(APPEND bad "a cbcaot that failed: the image d.img did not stay\n")
endif()

if(bad)
    message(FATAL_ERROR "${bad}")
endif()
