# SPDX-License-Identifier: GPL-3.0-or-later
# A boot sector of the tests' own on the Q35 machine (tests/sys/q35/tests.cmake): SRC assembled, padded to a
# 1 MiB disk, booted by SeaBIOS; its debugcon must say WANT and a newline after the sector's start, as QEMU
# 11.1.2 -machine q35 says them for the same disk (-debugcon with isa-debugcon.iobase=0x402).
# cmake -DKIT=<kit> -DBIOS=<bios-256k.bin> -DNASM=<nasm> -DSRC=<x.asm> -DOUT=<dir> -DWANT=<text> -P boot.cmake
cmake_minimum_required(VERSION 3.28)
file(MAKE_DIRECTORY ${OUT})
get_filename_component(name ${SRC} NAME_WE)
execute_process(COMMAND ${NASM} -f bin -o ${OUT}/${name}.img ${SRC} RESULT_VARIABLE rc ERROR_VARIABLE err)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "nasm: ${err}")
endif()
execute_process(COMMAND truncate -s 1M ${OUT}/${name}.img RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "truncate could not pad the image to 1 MiB")
endif()
execute_process(COMMAND ${KIT} --no-gpu --headless --deterministic --bios ${BIOS} --hda ${OUT}/${name}.img --frames 300
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 280)
file(REMOVE ${OUT}/${name}.img)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "exit ${rc} (wanted 0): ${err}")
endif()
string(FIND "${out}" "Booting from 0000:7c00\n${WANT}\n" k)
if(k EQUAL -1)
    string(FIND "${out}" "Booting from 0000:7c00" b)
    string(SUBSTRING "${out}" ${b} 200 got)
    message(FATAL_ERROR "${name}: no [${WANT}] after the boot sector's start; got:\n${got}")
endif()
message("${WANT} at ${k}")
