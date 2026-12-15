# SPDX-License-Identifier: GPL-3.0-or-later
# SeaBIOS's POST on the Q35 machine (tests/sys/q35/tests.cmake): the lines its debugcon writes, in order, as
# QEMU 11.1.2 -machine q35 shows them for the same steps.
# cmake -DKIT=<kit> -DBIOS=<bios-256k.bin> -P post.cmake
cmake_minimum_required(VERSION 3.28)
execute_process(COMMAND ${KIT} --no-gpu --headless --deterministic --bios ${BIOS} --frames 900
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 280)
set(failed "")
if(NOT rc EQUAL 0)
    string(APPEND failed "\n  exit ${rc} (wanted 0): ${err}")
endif()
set(at 0)
foreach(want
        "SeaBIOS (version rel-"
        "Running on QEMU (q35)"
        "Found QEMU fw_cfg"
        "QEMU fw_cfg DMA interface supported"
        "Relocating init"
        "Using pmtimer, ioport 0x"
        "Found 1 cpu(s)"
        "Scan for VGA option rom"
        "Start SeaVGABIOS"
        "PS2 keyboard initialized"
        "Found 1 serial ports"
        "No bootable device.")
    string(SUBSTRING "${out}" ${at} -1 rest)
    string(FIND "${rest}" "${want}" k)
    if(k EQUAL -1)
        string(APPEND failed "\n  no line [${want}] after the one before it")
    else()
        math(EXPR at "${at} + ${k}")
    endif()
    message("${want}: at ${at}")
endforeach()
if(failed)
    message(FATAL_ERROR "SeaBIOS's POST on the Q35:${failed}")
endif()
