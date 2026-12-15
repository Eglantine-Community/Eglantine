# SPDX-License-Identifier: GPL-3.0-or-later
# The Xbox One's loader, CPU and HLE on a PE32+ executable of our own:
# mkxone.c (built with CC) writes OUT/xone.exe; the emulator binary loads and runs NAME,
# headless and deterministic, checking exit code 42 and each string in WANT.
# cmake -DCC=... -DKIT=... -DSRC=<tests/sys/xone> -DOUT=... -DNAME=... "-DWANT=..." -P load.cmake
cmake_minimum_required(VERSION 3.28)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CC} -std=c99 -O1 -o ${OUT}/mkxone ${SRC}/mkxone.c RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "${SRC}/mkxone.c does not build")
endif()
execute_process(COMMAND ${OUT}/mkxone ${OUT} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "mkxone failed")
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
