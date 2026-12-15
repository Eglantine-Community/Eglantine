# SPDX-License-Identifier: GPL-3.0-or-later
# The cases of a test m6502_sst_<set>: build sst.c (SST) with the host
# compiler CC, run it on the set's folder DIR (file names <op>SUFFIX, the
# registers REGS, N cases per opcode, every STRIDE-th) as set NAME, and
# write its output to OUT. OPS (optional): the opcodes to take.
cmake_minimum_required(VERSION 3.28)
get_filename_component(dir ${OUT} DIRECTORY)
file(MAKE_DIRECTORY ${dir})
execute_process(COMMAND ${CC} -std=c99 -O2 -o ${OUT}.gen ${SST} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "${SST} does not build")
endif()
execute_process(COMMAND ${OUT}.gen ${DIR} ${SUFFIX} ${REGS} ${N} ${STRIDE} ${NAME} ${OPS}
    OUTPUT_FILE ${OUT} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "sst ${DIR} failed")
endif()
