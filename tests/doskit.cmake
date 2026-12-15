# SPDX-License-Identifier: GPL-3.0-or-later
# doskit.cmake: a DOS kit built for one audio host (XSPE_AUDIO_HOST, cmake/switch.cmake): the N64's interpreted
# hle build of docs/run.md, "MS-DOS", configured in its own folder and its kit target built, through GATE (a
# command that holds one of a few build slots, empty for none: a kit build takes GBs). It passes when the binary
# links: only the chip's tables, solver and writer are in it (tools/dosload/dosprog.cmake dos_audio). A test's kit:
# no wait for the device (XSPE_AUDIO_PACE=free, docs/audio.md "Pacing").
# cmake -DSRC=<source> -DOUT=<build folder> -DAUDIO=<host> -DCC=<clang> "-DGATE=<command>" -P doskit.cmake
cmake_minimum_required(VERSION 3.28)
execute_process(COMMAND ${CMAKE_COMMAND} -S ${SRC} -B ${OUT} -G Ninja -DCMAKE_C_COMPILER=${CC}
        -DXSPE_PLATFORM=dos -DXSPE_HOST=i386 -DXSPE_I386_MODELS=i486 -DXSPE_MACHINE=n64 -DXSPE_MODE=hle
        -DXSPE_MACHINE_INTERP=ON -DXSPE_AUDIO_HOST=${AUDIO} -DXSPE_AUDIO_PACE=free
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "configuring ${OUT} (XSPE_AUDIO_HOST=${AUDIO}) failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${GATE} ninja -C ${OUT} kit
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    string(LENGTH "${out}" n)
    if(n GREATER 4000)
        math(EXPR n "${n} - 4000")
        string(SUBSTRING "${out}" ${n} -1 out)
    endif()
    message(FATAL_ERROR "the kit of ${OUT} (XSPE_AUDIO_HOST=${AUDIO}) failed (${rc}): ${out}${err}")
endif()
file(GLOB kits ${OUT}/kit.n64.*)
if(NOT kits)
    message(FATAL_ERROR "no ${OUT}/kit.n64.* after the build")
endif()
message("${kits}: XSPE_AUDIO_HOST=${AUDIO}")
