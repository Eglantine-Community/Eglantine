# SPDX-License-Identifier: GPL-3.0-or-later
# wii_rec's DOL, made from this directory's assembly (no game content): llvm-mc assembles prog.s
# for 32-bit big-endian PowerPC and llvm-objcopy extracts .text as OUT/prog.dol.
cmake_minimum_required(VERSION 3.28)
function(run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${ARGN}: ${rc}\n${out}${err}")
    endif()
endfunction()
file(MAKE_DIRECTORY ${OUT})
run(${MC} --triple=powerpc-unknown-unknown -filetype=obj -o ${OUT}/prog.o ${SRC}/prog.s)
run(${OBJCOPY} -O binary --only-section=.text ${OUT}/prog.o ${OUT}/prog.dol)
