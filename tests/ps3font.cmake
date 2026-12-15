# SPDX-License-Identifier: GPL-3.0-or-later
# cmake/ps3.cmake's font stand-ins without the network: a cpmfile.json of file:// entries, the Latin face there and
# the three others at urls that cannot be read. The configure goes on (file(DOWNLOAD ... EXPECTED_HASH) stopped it
# at the first: "cannot compute hash on failed download"), each of the three a warning that names it and the fonts
# the kit refuses for it, and <gen>/ps3font.lisp gives the kit the Latin face's path and an empty one for each other.
#   cmake -DSRC=<source tree> -DBIN=<scratch folder> -P tests/ps3font.cmake
cmake_minimum_required(VERSION 3.28)
# The configure is a cmake of its own (-DCONFIGURE=ON), whose exit status and messages the first checks.
if(CONFIGURE)
    set(XSPE_MACHINE ps3)
    set(PROJECT_SOURCE_DIR ${BIN}/src)
    set(CPM_SOURCE_CACHE ${BIN}/cache)
    set(XSPE_GEN_DIR ${BIN}/gen)
    include(${SRC}/cmake/ps3.cmake)
    return()
endif()

file(REMOVE_RECURSE ${BIN})
file(WRITE ${BIN}/fonts/latin.ttf "a Latin face\n")
file(SHA512 ${BIN}/fonts/latin.ttf h)
set(json "{\n  \"noto-sans\": {\"hash\": \"${h}\", \"package\": \"NotoSans\", \"url\": \"file://${BIN}/fonts/latin.ttf\", \"version\": \"v1\"}")
foreach(key noto-sans-jp noto-sans-sc noto-sans-kr)
    string(APPEND json ",\n  \"${key}\": {\"hash\": \"${h}\", \"package\": \"${key}\", \"url\": \"file://${BIN}/fonts/${key}.otf\", \"version\": \"v1\"}")
endforeach()
file(WRITE ${BIN}/src/cpmfile.json "${json}\n}\n")

execute_process(COMMAND ${CMAKE_COMMAND} -DSRC=${SRC} -DBIN=${BIN} -DCONFIGURE=ON -P ${CMAKE_CURRENT_LIST_FILE}
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
set(output "${o}${e}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the configure stopped (exit ${rc}):\n${output}")
endif()
# TEXT in the output, its spaces and line breaks taken as one (CMake wraps a warning's lines)
string(REGEX REPLACE "[ \n]+" " " flat "${output}")
function(want what text)
    string(REGEX REPLACE "[ \n]+" " " text "${text}")
    string(FIND "${flat}" "${text}" at)
    if(at EQUAL -1)
        message(SEND_ERROR "${what}: no \"${text}\" in:\n${output}")
    endif()
endfunction()
foreach(pair "noto-sans-jp;Japanese" "noto-sans-sc;Simplified Chinese" "noto-sans-kr;Korean")
    list(GET pair 0 key)
    list(GET pair 1 script)
    want("${key}'s warning" "cpmfile.json's ${key} (file://${BIN}/fonts/${key}.otf) could not be had (37;")
    want("${key}'s consequence" "the kit will refuse the firmware's ${script} fonts, which it stands in for")
endforeach()
string(FIND "${output}" "noto-sans (" at)
if(NOT at EQUAL -1)
    message(SEND_ERROR "a warning for the Latin face, which is there:\n${output}")
endif()

file(READ ${BIN}/gen/ps3font.lisp lisp)
foreach(line "(0 (fs-put-literal ea 0 \"${BIN}/cache/notosans/v1/latin.ttf\"))"
             "(1 (fs-put-literal ea 0 \"\"))" "(2 (fs-put-literal ea 0 \"\"))" "(3 (fs-put-literal ea 0 \"\"))")
    string(FIND "${lisp}" "${line}" at)
    if(at EQUAL -1)
        message(SEND_ERROR "no ${line} in gen/ps3font.lisp:\n${lisp}")
    endif()
endforeach()
