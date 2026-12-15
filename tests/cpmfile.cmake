# SPDX-License-Identifier: GPL-3.0-or-later
# cmake/cpmfile.cmake's xspe_cpm_file on file:// entries, without the network: a file fetched into the cache, then
# taken from there with its url gone; one whose SHA-512 differs from the pin and one whose url cannot be read, each
# a warning that names the entry, why and the consequence, OUT empty, nothing left in the cache, and the configure
# going on: a download that fails is no error (as file(DOWNLOAD ... EXPECTED_HASH) makes it).
#   cmake -DSRC=<source tree> -DBIN=<scratch folder> -P tests/cpmfile.cmake
cmake_minimum_required(VERSION 3.28)
# Each case is a cmake of its own (-DKEY=...), whose exit status and messages the first checks.
if(DEFINED KEY)
    include(${SRC}/cmake/cpmfile.cmake)
    set(CPM_SOURCE_CACHE ${BIN}/cache)
    file(READ ${BIN}/cpmfile.json json)
    xspe_cpm_file("${json}" ${KEY} out "the test goes without it")
    message("OUT=${out}")
    return()
endif()

file(REMOVE_RECURSE ${BIN})
file(WRITE ${BIN}/src/a.bin "the pinned bytes\n")
file(SHA512 ${BIN}/src/a.bin h)
string(REPEAT 0 128 zero)
file(WRITE ${BIN}/cpmfile.json "{
  \"good\": {\"hash\": \"${h}\", \"package\": \"Pkg\", \"url\": \"file://${BIN}/src/a.bin\", \"version\": \"v1\"},
  \"bad\": {\"hash\": \"${zero}\", \"package\": \"Pkg\", \"url\": \"file://${BIN}/src/a.bin\", \"version\": \"v2\"},
  \"gone\": {\"hash\": \"${h}\", \"package\": \"Pkg\", \"url\": \"file://${BIN}/src/gone.bin\", \"version\": \"v3\"}
}")

# run the case KEY -> its output (stdout then stderr) in OUTPUT; a non-zero exit is a failure
function(run_case key)
    execute_process(COMMAND ${CMAKE_COMMAND} -DSRC=${SRC} -DBIN=${BIN} -DKEY=${key} -P ${CMAKE_CURRENT_LIST_FILE}
        OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(SEND_ERROR "${key}: the configure stopped (exit ${rc}):\n${o}${e}")
    endif()
    set(output "${o}${e}" PARENT_SCOPE)
endfunction()
# TEXT in the last case's output, its spaces and line breaks taken as one (CMake wraps a warning's lines)
function(want key what text)
    string(REGEX REPLACE "[ \n]+" " " flat "${output}")
    string(REGEX REPLACE "[ \n]+" " " text "${text}")
    string(FIND "${flat}" "${text}" at)
    if(at EQUAL -1)
        message(SEND_ERROR "${key}: ${what}: no \"${text}\" in:\n${output}")
    endif()
endfunction()
function(want_not key what text)
    string(FIND "${output}" "${text}" at)
    if(NOT at EQUAL -1)
        message(SEND_ERROR "${key}: ${what}: \"${text}\" in:\n${output}")
    endif()
endfunction()

run_case(good)
want(good "fetched into the cache" "OUT=${BIN}/cache/pkg/v1/a.bin ")
want_not(good "no warning" "could not be had")
file(READ ${BIN}/cache/pkg/v1/a.bin got)
if(NOT got STREQUAL "the pinned bytes\n")
    message(SEND_ERROR "good: the cached file holds \"${got}\"")
endif()

run_case(bad)
want(bad "the SHA-512 said" "cpmfile.json's bad (file://${BIN}/src/a.bin) could not be had (its SHA-512 is ${h}, not the ${zero} pinned): the test goes without it")
want(bad "OUT empty" "OUT= ")

file(REMOVE ${BIN}/src/a.bin)
run_case(good)
want(good "taken from the cache, its url gone" "OUT=${BIN}/cache/pkg/v1/a.bin ")
want_not(good "no download, no warning" "could not be had")

run_case(gone)
want(gone "the download's status said" "cpmfile.json's gone (file://${BIN}/src/gone.bin) could not be had (37;")
want(gone "and the consequence" "): the test goes without it")
want(gone "OUT empty" "OUT= ")

foreach(f ${BIN}/cache/pkg/v2/a.bin ${BIN}/cache/pkg/v2/a.bin.part ${BIN}/cache/pkg/v3/gone.bin ${BIN}/cache/pkg/v3/gone.bin.part)
    if(EXISTS ${f})
        message(SEND_ERROR "${f} left in the cache")
    endif()
endforeach()
