# SPDX-License-Identifier: GPL-3.0-or-later
# A tests/xcc program as xcc --exe made it, with driver.c, run by the kit of XSPE_MACHINE=cbc
# (src/sys/cbc): deterministic (no pacing, and no pace line in its output) and quiet (--log 0), so what
# it prints is the program's alone; compared (stdout, then stderr) with the golden file its lowered run
# is checked against. A status other than 0 fails, with what it printed.
# cmake -DKIT=... -DIMAGE=f.exe -DEXPECTED=f.out -P kit.cmake
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../goldcmp.cmake)
execute_process(COMMAND ${KIT} --deterministic --log 0 ${IMAGE}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 500)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the kit ended with ${rc} on ${IMAGE}:\n${out}${err}")
endif()
golden_check("${out}${err}" "${EXPECTED}")
