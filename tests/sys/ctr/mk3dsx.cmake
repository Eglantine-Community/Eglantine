# SPDX-License-Identifier: GPL-3.0-or-later
# The kernel tests' programs, made from this directory's assembly with no linker: llvm-mc assembles (A32 for the
# ARM11's ARMv6K, with ctrtest.inc, which they share) and llvm-objcopy takes the text section as the 3DSX, whose
# header and relocation headers are the file's first bytes and whose code reaches its own strings pc-relative.
# -DMC= -DOBJCOPY= -DSRC= -DOUT= "-DPROGS=svcinfo;...": OUT/<prog>.3dsx from SRC/<prog>.s.
cmake_minimum_required(VERSION 3.28)
function(run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${ARGN}: ${rc}\n${out}${err}")
    endif()
endfunction()
file(MAKE_DIRECTORY ${OUT})
foreach(prog ${PROGS})
    run(${MC} --triple=armv6k-none-eabi -filetype=obj -I ${SRC} -o ${OUT}/${prog}.o ${SRC}/${prog}.s)
    run(${OBJCOPY} -O binary --only-section=.text ${OUT}/${prog}.o ${OUT}/${prog}.3dsx)
endforeach()
