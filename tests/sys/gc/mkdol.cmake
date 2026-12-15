# SPDX-License-Identifier: GPL-3.0-or-later
# gc_rec's DOL, made from this directory's assembly (no game content): llvm-mc assembles rec.s for the 32-bit
# big-endian PowerPC, its DOL header and code in one text section, and llvm-objcopy takes that section as the file.
# -DMC= -DOBJCOPY= -DSRC= -DOUT=: OUT/rec.dol.
cmake_minimum_required(VERSION 3.28)
function(run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${ARGN}: ${rc}\n${out}${err}")
    endif()
endfunction()
file(MAKE_DIRECTORY ${OUT})
run(${MC} --triple=powerpc-unknown-unknown -filetype=obj -o ${OUT}/rec.o ${SRC}/rec.s)
run(${OBJCOPY} -O binary --only-section=.text ${OUT}/rec.o ${OUT}/rec.dol)
