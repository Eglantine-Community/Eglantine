# SPDX-License-Identifier: GPL-3.0-or-later
# The loader tests' images: ctrload.s assembled as raw code (llvm-mc, llvm-objcopy: its text section), then
# mkctr.c (with tools/emummc's ciphers) makes the NCCHs, CIAs, the cartridge image, the bundle and the made-up keys
# files from it. A home whose ~/.3ds holds aes_keys.txt (home/) and one that has none (nohome/), for the default
# place of the keys.
# -DMC= -DOBJCOPY= -DCC= -DSRC= -DEMUMMC= -DOUT=
cmake_minimum_required(VERSION 3.28)
function(run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${ARGN}: ${rc}\n${out}${err}")
    endif()
endfunction()
file(MAKE_DIRECTORY ${OUT} ${OUT}/home/.3ds ${OUT}/nohome)
run(${MC} --triple=armv6k-none-eabi -filetype=obj -I ${SRC} -o ${OUT}/ctrload.o ${SRC}/ctrload.s)
run(${OBJCOPY} -O binary --only-section=.text ${OUT}/ctrload.o ${OUT}/ctrload.bin)
run(${CC} -std=c99 -Wall -Wextra -Werror -O1 -D_POSIX_C_SOURCE=200809L -I${EMUMMC} -o ${OUT}/mkctr ${SRC}/mkctr.c
    ${EMUMMC}/crypt.c -lm)
run(${OUT}/mkctr ${OUT}/ctrload.bin ${OUT})
file(COPY ${OUT}/aes_keys.txt DESTINATION ${OUT}/home/.3ds)
