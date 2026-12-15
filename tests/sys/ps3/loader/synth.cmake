# SPDX-License-Identifier: GPL-3.0-or-later
# ps3_synth: a PPU program of ours (synth.s), assembled by llvm-mc and linked by
# ld.lld (synth.ld) into a 64-bit big-endian ELF executable, then run by the
# kit with no GPU on the deterministic scheduler. It has no import and no
# process parameter: the loader takes its two segments and its entry OPD, and
# LV2's system calls answer it. Passes when the run says the line the program
# writes, with the sum 5050 (13BAh), and the program's exit status is 0.
# -DKIT= -DMC= -DLD= -DSRC= -DOUT=
cmake_minimum_required(VERSION 3.28)
function(run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${ARGN}: ${rc}\n${out}${err}")
    endif()
endfunction()
file(MAKE_DIRECTORY ${OUT}/fs)
run(${MC} --triple=powerpc64-unknown-unknown -filetype=obj -o ${OUT}/synth.o ${SRC}/synth.s)
run(${LD} -m elf64ppc -static -T ${SRC}/synth.ld -o ${OUT}/synth.elf ${OUT}/synth.o)
execute_process(COMMAND ${KIT} --no-gpu --deterministic --fs-root ${OUT}/fs ${OUT}/synth.elf
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
string(REGEX MATCHALL "(elf|synth|process|run): [^\n]*|process exit [^\n]*" lines "${out}${err}")
foreach(l ${lines})
    message("${l}")
endforeach()
if(NOT out MATCHES "synth: a PPU program of ours, sum 000013BA\n")
    message(FATAL_ERROR "ps3_synth: the program's line is not in the run's output (exit ${rc}):\n${out}${err}")
endif()
if(NOT out MATCHES "process exit 0\n" OR NOT rc EQUAL 0)
    message(FATAL_ERROR "ps3_synth: the program did not exit 0 (kit exit ${rc}):\n${out}${err}")
endif()
