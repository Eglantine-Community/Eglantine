# SPDX-License-Identifier: GPL-3.0-or-later
# gba_eeprom_file: eeprom.s run with --saves into an empty file system root (-DKIT= -DROM= -DFS=): the EEPROM's
# file, FS/gba/XSPE.sav, is the 512-byte chip's, FFh where nothing was written, its block 1 (bytes 8-15) the bits the
# program wrote: 0123456789ABCDEFh.
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${FS})
file(MAKE_DIRECTORY ${FS})
execute_process(COMMAND ${KIT} --headless --no-gpu --deterministic --frames 10 --saves --fs-root ${FS} ${ROM}
    RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the kit: exit ${rc}\n${out}${err}")
endif()
set(sav ${FS}/gba/XSPE.sav)
if(NOT EXISTS ${sav})
    message(FATAL_ERROR "no ${sav}: the save was not written\n${out}${err}")
endif()
file(SIZE ${sav} size)
file(READ ${sav} block OFFSET 8 LIMIT 8 HEX)
file(READ ${sav} first OFFSET 0 LIMIT 8 HEX)
if(NOT size EQUAL 512 OR NOT block STREQUAL "0123456789abcdef" OR NOT first STREQUAL "ffffffffffffffff")
    message(FATAL_ERROR "${sav}: ${size} bytes, block 0 ${first}, block 1 ${block}; want 512 bytes, ffffffffffffffff, "
        "0123456789abcdef")
endif()
