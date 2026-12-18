# SPDX-License-Identifier: GPL-3.0-or-later
# cmake -DKIT=... -DROM=... -DNATIVE=... -P same.cmake: the varvara machine's run of ROM (a C
# program lowered to Uxn by src/isel/aot.lisp + src/isel/uxn.lisp) against the native build's run: the same
# output and both exit statuses 0
cmake_minimum_required(VERSION 3.28)
execute_process(COMMAND ${KIT} --no-gpu --deterministic --log 0 ${ROM}
    OUTPUT_VARIABLE got RESULT_VARIABLE rc_got)
execute_process(COMMAND ${NATIVE} OUTPUT_VARIABLE want RESULT_VARIABLE rc_want)
if(NOT rc_got EQUAL 0 OR NOT rc_want EQUAL 0)
    message(FATAL_ERROR "varvara: exit ${rc_got}, native: exit ${rc_want}")
endif()
if(NOT got STREQUAL want)
    message(FATAL_ERROR "the outputs differ:\n--- native\n${want}--- varvara\n${got}")
endif()
string(LENGTH "${got}" n)
message(STATUS "the same ${n} bytes")
