# SPDX-License-Identifier: GPL-3.0-or-later
# The GBA tests' cartridges, made from this directory's assembly: llvm-mc assembles (A32 and T16 for ARMv4T) and
# llvm-objcopy takes the text section as the ROM image, which starts at 08000000h, so no linker is needed: the
# code reaches its own addresses pc-relative or as 08000000h plus an offset the assembler works out, and calls with
# MOV LR, PC and B (llvm-mc leaves a BL to the linker, even within the section).
# -DMC= -DOBJCOPY= -DSRC= -DOUT= "-DROMS=boot;...": OUT/<rom>.gba from SRC/<rom>.s.
cmake_minimum_required(VERSION 3.28)
function(run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${ARGN}: ${rc}\n${out}${err}")
    endif()
endfunction()
file(MAKE_DIRECTORY ${OUT})
foreach(rom ${ROMS})
    run(${MC} --triple=armv4t-none-eabi -filetype=obj -o ${OUT}/${rom}.o ${SRC}/${rom}.s)
    run(${OBJCOPY} -O binary --only-section=.text ${OUT}/${rom}.o ${OUT}/${rom}.gba)
endforeach()
