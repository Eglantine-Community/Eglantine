# SPDX-License-Identifier: GPL-3.0-or-later
# cmake -DROOT=<source> -DBIN=<dir> -P enable_testing.cmake: XSPE_ENABLE_TESTING in three trees of the one-test project
# tests/cmake/enable_testing/: a new tree (OFF, said, no test), a new tree given ON (its test), and a tree configured
# before the option existed (ON, said, its test).
cmake_minimum_required(VERSION 3.28)
function(configure dir out)
    execute_process(COMMAND ${CMAKE_COMMAND} -S ${ROOT}/tests/cmake/enable_testing -B ${dir} -G Ninja -DROOT=${ROOT}
                            ${ARGN}
                    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE r)
    if(NOT r EQUAL 0)
        message(FATAL_ERROR "configuring ${dir} ${ARGN}: exit ${r}\n${o}\n${e}")
    endif()
    set(${out} "${o}" PARENT_SCOPE)
endfunction()
function(tests dir out)
    execute_process(COMMAND ${CMAKE_CTEST_COMMAND} --test-dir ${dir} -N OUTPUT_VARIABLE o RESULT_VARIABLE r)
    string(REGEX MATCH "Total Tests: ([0-9]+)" m "${o}")
    set(${out} "${CMAKE_MATCH_1}" PARENT_SCOPE)
endfunction()
function(expect what got want)
    if(NOT "${got}" STREQUAL "${want}")
        message(FATAL_ERROR "${what}: got '${got}', want '${want}'")
    endif()
    message("ok ${what}")
endfunction()
file(REMOVE_RECURSE ${BIN}/new ${BIN}/on ${BIN}/old)

configure(${BIN}/new o)
tests(${BIN}/new n)
string(FIND "${o}" "XSPE_ENABLE_TESTING is OFF: no test is configured" said)
expect("a new tree: OFF, said, no test" "${n} ${said}" "0 ${said}")
if(said EQUAL -1)
    message(FATAL_ERROR "a new tree: the OFF line is not said:\n${o}")
endif()

configure(${BIN}/on o -DXSPE_ENABLE_TESTING=ON)
tests(${BIN}/on n)
expect("a new tree given ON: its test" "${n}" "1")

configure(${BIN}/old o -DOLD=ON)
configure(${BIN}/old o -DOLD=OFF)
tests(${BIN}/old n)
string(FIND "${o}" "configured before the option existed, so it keeps its tests (ON)" said)
if(said EQUAL -1)
    message(FATAL_ERROR "a tree from before the option: the ON line is not said:\n${o}")
endif()
expect("a tree from before the option: ON, said, its test" "${n}" "1")
