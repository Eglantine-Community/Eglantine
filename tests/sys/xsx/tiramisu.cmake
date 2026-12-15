# SPDX-License-Identifier: GPL-3.0-or-later
# A program of Tiramisu, a UWP Dev Mode app (a "Windows PE runtime", not a GDK title), from its package
# MSIX (XSPE_XSX_TIRAMISU; nothing of it is in git): NAME unpacked from it into OUT, then the emulator
# binary run on it, headless and deterministic, with ARGS (a list; --insns 1: map and bind it, no more);
# its exit code must be RC and its log must hold each of WANT (a list).
# cmake -DKIT=... -DMSIX=... -DOUT=... -DNAME=... "-DARGS=..." -DRC=... "-DWANT=..." -P tiramisu.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
file(ARCHIVE_EXTRACT INPUT ${MSIX} DESTINATION ${OUT} PATTERNS ${NAME})
if(NOT EXISTS ${OUT}/${NAME})
    message(FATAL_ERROR "${MSIX} has no ${NAME}")
endif()
execute_process(COMMAND ${KIT} --no-gpu --deterministic --headless ${ARGS} ${OUT}/${NAME}
    OUTPUT_FILE ${OUT}/${NAME}.log ERROR_FILE ${OUT}/${NAME}.err RESULT_VARIABLE rc TIMEOUT 120)
if(NOT rc EQUAL ${RC})
    message(FATAL_ERROR "the binary exited with ${rc}, not ${RC}, on ${NAME}: ${OUT}/${NAME}.log")
endif()
file(READ ${OUT}/${NAME}.log log)
foreach(want ${WANT})
    string(FIND "${log}" "${want}" at)
    if(at LESS 0)
        message(FATAL_ERROR "${NAME}: no \"${want}\" in ${OUT}/${NAME}.log")
    endif()
endforeach()
