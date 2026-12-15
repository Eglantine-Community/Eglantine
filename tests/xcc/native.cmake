# SPDX-License-Identifier: GPL-3.0-or-later
# A tests/xcc program built by the C compiler of the build: run it and
# compare what it prints (stdout, then stderr) with the golden file its
# lowered run is checked against (lowcmp.cmake's form: no exit line); a
# status other than 0 fails.
# cmake -DPROG=... -DEXPECTED=f.out [-DSRC=...] [-DBIN=...] -P native.cmake
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../goldcmp.cmake)
execute_process(COMMAND ${PROG} OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "${PROG} ended with ${rc}: ${err}")
endif()
golden_check("${out}${err}" "${EXPECTED}")
