# SPDX-License-Identifier: GPL-3.0-or-later
# The hold of SCRIPT (tests/amberlith/disc.cmake or card.cmake) on the image, before any run: a file
# whose sha256 is not the one pinned, and one that is not there, each stop it with an error naming the
# sha256 found and the one pinned, or the file and the one pinned. Then, for disc.cmake alone (card.cmake
# reads its report from the machine's card and has no PIECES or CARDS), its reading of a run that gives its lines
# in pieces of 254 bytes (PIECES=1, the PS1's): a line of over 254 bytes in two pieces, one of exactly 254 in its
# piece and an empty one, and one whose detail has a "[" and no "]", read back as the cases they are, by a
# stand-in binary that prints them; and with CARDS=1, a run whose binary made no memory card under OUT/fs refused.
# cmake -DSCRIPT=<disc.cmake or card.cmake> -DOUT=<dir> -P check.cmake
cmake_minimum_required(VERSION 3.28)
get_filename_component(script_name "${SCRIPT}" NAME)
if(NOT script_name MATCHES "^(disc|card)\\.cmake$")
    message(FATAL_ERROR "SCRIPT=${SCRIPT}: check.cmake knows tests/amberlith/disc.cmake and card.cmake")
endif()
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
file(WRITE ${OUT}/disc.iso "not the release's image")
file(SHA256 ${OUT}/disc.iso found)
set(pinned 0000000000000000000000000000000000000000000000000000000000000000)
function(run files)
    execute_process(COMMAND ${CMAKE_COMMAND} -DKIT=/nonexistent/kit -DIMAGE=${OUT}/disc.iso "-DFILES=${files}"
        -DEXPECTED=${OUT}/never.out -DOUT=${OUT}/run -DFRAMES=1 -DTIMEOUT=10 -P ${SCRIPT}
        RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    string(REGEX REPLACE "[ \t\r\n]+" " " text "${out}${err}")
    set(rc ${rc} PARENT_SCOPE)
    set(text "${text}" PARENT_SCOPE)
endfunction()
run("disc.iso=${pinned}")
if(rc EQUAL 0 OR NOT text MATCHES "disc.iso has sha256 ${found}; tests/amberlith/release.cmake pins ${pinned}")
    message(FATAL_ERROR "another image: rc ${rc}, no error naming both:\n${text}")
endif()
run("disc.bin=${pinned}")
if(rc EQUAL 0 OR NOT text MATCHES "no ${OUT}/disc.bin: tests/amberlith/release.cmake pins it at sha256 ${pinned}")
    message(FATAL_ERROR "a missing file: rc ${rc}, no error naming it:\n${text}")
endif()
if(script_name STREQUAL "card.cmake")
    message("${script_name}: another image: refused naming both sha256; a missing file: refused naming it")
    return()
endif()
# the stand-in binary: prints the file beside it, whatever it is given
file(WRITE ${OUT}/pieces.txt "")
string(REPEAT "x" 200 long)
set(first "{\"type\":\"case\",\"suite\":\"s\",\"name\":\"a long line\",\"tier\":\"exact\",\"result\":\"fail\",\"detail\":\"${long}\"}")
set(second_head "{\"type\":\"case\",\"suite\":\"s\",\"name\":\"")
set(second_tail "\",\"tier\":\"none\",\"result\":\"pass\",\"detail\":\"\"}")
string(LENGTH "${second_head}${second_tail}" around)
math(EXPR fill "254 - ${around}")
string(REPEAT "y" ${fill} name)
set(second "${second_head}${name}${second_tail}")
string(LENGTH "${first}" first_length)
string(SUBSTRING "${first}" 0 254 first_a)
string(SUBSTRING "${first}" 254 -1 first_b)
# a detail with a "[" and no "]", as a detail cut at its piece's end has, before the summary
set(bracket "{\"type\":\"case\",\"suite\":\"s\",\"name\":\"a bracket\",\"tier\":\"none\",\"result\":\"fail\",\"detail\":\"[cut\"}")
file(WRITE ${OUT}/pieces.txt "${first_a}\n${first_b}\n${second}\n\n${bracket}\n{\"type\":\"summary\",\"passed\":1,\"failed\":2,\"skipped\":0,\"crashed\":0}\n")
file(WRITE ${OUT}/fakekit "#!/bin/sh\ncat '${OUT}/pieces.txt'\n")
file(CHMOD ${OUT}/fakekit PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE)
file(WRITE ${OUT}/want.out "summary: passed=1 failed=2 skipped=0 crashed=0\nfail s: a long line\nfail s: a bracket\n")
execute_process(COMMAND ${CMAKE_COMMAND} -DKIT=${OUT}/fakekit -DIMAGE=${OUT}/disc.iso "-DFILES=disc.iso=${found}"
    -DEXPECTED=${OUT}/want.out -DOUT=${OUT}/pieces -DFRAMES=1 -DTIMEOUT=10 -DSUMMARY=1 -DPIECES=1 -P ${SCRIPT}
    RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
if(NOT rc EQUAL 0 OR NOT first_length GREATER 254 OR NOT fill GREATER 0)
    message(FATAL_ERROR "lines in pieces of 254 (one of ${first_length} bytes, one of 254): rc ${rc}\n${out}${err}")
endif()
# CARDS=1 with a binary that made no card (the stand-in makes none): refused, naming the card it looked for
execute_process(COMMAND ${CMAKE_COMMAND} -DKIT=${OUT}/fakekit -DIMAGE=${OUT}/disc.iso "-DFILES=disc.iso=${found}"
    -DEXPECTED=${OUT}/want.out -DOUT=${OUT}/cards -DFRAMES=1 -DTIMEOUT=10 -DSUMMARY=1 -DPIECES=1 -DCARDS=1 -P ${SCRIPT}
    RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
string(REGEX REPLACE "[ \t\r\n]+" " " text "${out}${err}")
if(rc EQUAL 0 OR NOT text MATCHES "left no ${OUT}/cards/fs/ps1/card1.mcd nor ${OUT}/cards/fs/ps2/mcard0.bin: it had no memory card")
    message(FATAL_ERROR "CARDS=1 and no card made: rc ${rc}, no error naming the card:\n${text}")
endif()
message("${script_name}: another image: refused naming both sha256; a missing file: refused naming it; lines in "
    "pieces of 254: read whole; a run that was to have cards and made none: refused")
