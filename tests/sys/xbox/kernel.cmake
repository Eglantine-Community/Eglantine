# SPDX-License-Identifier: GPL-3.0-or-later
# The kernel on a program of our own: mkxbe.c (built with CC) writes OUT/test.iso; the emulator binary boots
# it, headless and deterministic, with OUT/fs as its file system root. The program's steps (mkxbe.c) must all
# pass: it ends with HalReturnToFirmware(2), never KeBugCheck, its file on the hard disk holds "ok", the
# disk's config area (Partition0) holds the word it wrote, the NV2A's pusher took its one word, and the
# GPU's interrupt routine ran at the vblank.
# cmake -DCC=... -DKIT=... -DSRC=<tests/sys/xbox> -DOUT=... -P kernel.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT}/fs)
execute_process(COMMAND ${CC} -std=c99 -O1 -o ${OUT}/mkxbe ${SRC}/mkxbe.c RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "${SRC}/mkxbe.c does not build")
endif()
execute_process(COMMAND ${OUT}/mkxbe ${OUT} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "mkxbe failed")
endif()
execute_process(COMMAND ${KIT} --headless --no-gpu --deterministic --frames 60 --fs-root ${OUT}/fs ${OUT}/test.iso
    OUTPUT_FILE ${OUT}/run.log ERROR_FILE ${OUT}/run.err RESULT_VARIABLE rc)
file(READ ${OUT}/run.log log)
file(READ ${OUT}/run.err err)
string(APPEND log "${err}")
foreach(want "xbe: title 58540001, debug keys 0, base 00010000, image 00004000, entry 00011000, thunks at 00012000 (37 imports), sections 3 (2 preloaded)"
             "DbgPrint: mkxbe: the program ran its steps"
             "kernel: HalReturnToFirmware(2): the program leaves; the run ends"
             "kernel: 2 threads made, 1 live"
             "2 DPCs run, 1 interrupt routines run"
             "run: NV2A push buffer words 1,"
             "run: ports: GPIO reads 1, writes 1; refusals 0"
             "run: APU reads 1, writes 0; accesses of nothing 0"
             "kernel calls 65")
    string(FIND "${log}" "${want}" at)
    if(at LESS 0)
        message(FATAL_ERROR "no \"${want}\" in ${OUT}/run.log (exit ${rc}):\n${log}")
    endif()
endforeach()
foreach(bad "KeBugCheck" "refused")
    string(FIND "${log}" "${bad}" at)
    if(NOT at LESS 0)
        message(FATAL_ERROR "\"${bad}\" in ${OUT}/run.log:\n${log}")
    endif()
endforeach()
# the disk's config area (Partition0): a file of 512 KiB, the word step 18 wrote in its sector 4
file(SIZE ${OUT}/fs/xbox/hdd/partition0 size)
if(NOT size EQUAL 524288)
    message(FATAL_ERROR "the config area xbox/hdd/partition0 is ${size} bytes, not 524288")
endif()
file(READ ${OUT}/fs/xbox/hdd/partition0 word OFFSET 2048 LIMIT 4 HEX)
if(NOT word STREQUAL "86523197")
    message(FATAL_ERROR "the config area's sector 4 begins with ${word}, not 86523197")
endif()
file(READ ${OUT}/fs/xbox/hdd/partition1/out.txt out)
if(NOT out STREQUAL "ok")
    message(FATAL_ERROR "the hard disk's out.txt holds \"${out}\", not \"ok\"")
endif()
