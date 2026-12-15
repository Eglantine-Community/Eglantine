# SPDX-License-Identifier: GPL-3.0-or-later
# The cases of gbsm83_sst: build sst.c (SST) with the host compiler CC, run it on the set's folder DIR (N cases
# of each opcode, every STRIDE-th), and write its output to OUT.
cmake_minimum_required(VERSION 3.28)
get_filename_component(dir ${OUT} DIRECTORY)
file(MAKE_DIRECTORY ${dir})
execute_process(COMMAND ${CC} -std=c99 -O2 -o ${OUT}.gen ${SST} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "${SST} does not build")
endif()
execute_process(COMMAND ${OUT}.gen ${DIR} ${N} ${STRIDE} OUTPUT_FILE ${OUT} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "sst ${DIR} failed")
endif()
