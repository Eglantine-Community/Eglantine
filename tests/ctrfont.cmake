# SPDX-License-Identifier: GPL-3.0-or-later
# cmake/ctr.cmake's shared font stand-in without the network: a cpmfile.json whose azahar-shared-font entry is a
# file:// url that cannot be read. The configure goes on (file(DOWNLOAD ... EXPECTED_HASH) stopped it: "cannot
# compute hash on failed download", #351), with a warning that names the entry and that APT will refuse the font, and
# <gen>/ctrfont.lisp gives the kit an empty path, which APT refuses by name (src/sys/ctr/service/font.lisp).
#   cmake -DSRC=<source tree> -DBIN=<scratch folder> -P tests/ctrfont.cmake
cmake_minimum_required(VERSION 3.28)
# The configure is a cmake of its own (-DCONFIGURE=ON), whose exit status and messages the first checks.
if(CONFIGURE)
    set(XSPE_MACHINE ctr)
    set(PROJECT_SOURCE_DIR ${BIN}/src)
    set(PROJECT_BINARY_DIR ${BIN}/build)
    set(CPM_SOURCE_CACHE ${BIN}/cache)
    set(XSPE_GEN_DIR ${BIN}/gen)
    include(${SRC}/cmake/ctr.cmake)
    return()
endif()

file(REMOVE_RECURSE ${BIN})
file(WRITE ${BIN}/src/cpmfile.json "{\n  \"azahar-shared-font\": {\"hash\": \"00\", \"package\": \"AzaharSharedFont\", \"url\": \"file://${BIN}/missing/shared_font.app.romfs.h\", \"version\": \"v1\"}\n}\n")

execute_process(COMMAND ${CMAKE_COMMAND} -DSRC=${SRC} -DBIN=${BIN} -DCONFIGURE=ON -P ${CMAKE_CURRENT_LIST_FILE}
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
set(output "${o}${e}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the configure stopped (exit ${rc}):\n${output}")
endif()
# TEXT in the output, its spaces and line breaks taken as one (CMake wraps a warning's lines)
string(REGEX REPLACE "[ \n]+" " " flat "${output}")
foreach(text "cpmfile.json's azahar-shared-font (file://${BIN}/missing/shared_font.app.romfs.h) could not be had (37;"
             "APT will refuse the shared font, which it stands in for")
    string(FIND "${flat}" "${text}" at)
    if(at EQUAL -1)
        message(SEND_ERROR "no \"${text}\" in:\n${output}")
    endif()
endforeach()
file(READ ${BIN}/gen/ctrfont.lisp lisp)
string(FIND "${lisp}" "(put-literal ea \"\")" at)
if(at EQUAL -1)
    message(SEND_ERROR "gen/ctrfont.lisp gives a path, not an empty one:\n${lisp}")
endif()
