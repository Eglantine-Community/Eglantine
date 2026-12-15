# SPDX-License-Identifier: GPL-3.0-or-later
# The Xbox Series X|S's loader, CPU and HLE on executables of our own:
# mkxsx.c (built with CC) writes OUT/xload.exe and OUT/xmem.exe, PE32+
# images that must be rebased; the emulator binary loads and runs NAME,
# headless and deterministic: its exit code (the entry's result) must be
# 42, every check of the program passed, and its log must hold each of
# WANT (a list).
# cmake -DCC=... -DKIT=... -DSRC=<tests/sys/xsx> -DOUT=... -DNAME=... "-DWANT=..." -P load.cmake
cmake_minimum_required(VERSION 3.28)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CC} -std=c99 -O1 -o ${OUT}/mkxsx ${SRC}/mkxsx.c RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "${SRC}/mkxsx.c does not build")
endif()
execute_process(COMMAND ${OUT}/mkxsx ${OUT} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "mkxsx failed")
endif()
execute_process(COMMAND ${KIT} --no-gpu --deterministic --headless ${OUT}/${NAME}
    OUTPUT_FILE ${OUT}/${NAME}.log ERROR_FILE ${OUT}/${NAME}.err RESULT_VARIABLE rc TIMEOUT 60)
if(NOT rc EQUAL 42)
    message(FATAL_ERROR "the binary exited with ${rc}, not 42, on ${NAME}: ${OUT}/${NAME}.log")
endif()
file(READ ${OUT}/${NAME}.log log)
foreach(want ${WANT})
    string(FIND "${log}" "${want}" at)
    if(at LESS 0)
        message(FATAL_ERROR "${NAME}: no \"${want}\" in ${OUT}/${NAME}.log")
    endif()
endforeach()
