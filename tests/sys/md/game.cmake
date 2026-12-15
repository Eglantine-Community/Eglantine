# SPDX-License-Identifier: GPL-3.0-or-later
# Boot a Mega Drive cartridge image (a local ROM, never in git) in the
# emulator binary, headless and deterministic without a presenter, for
# FRAMES frames, printing the hash of the displayed picture every EVERY
# frames; the hash lines and the summary's counts are compared with
# EXPECTED (tests/goldcmp.cmake; -DACCEPT=ON writes it). The log stays in
# OUT/log.txt; nothing of the image is printed.
# cmake -DKIT=... -DROM=... -DEXPECTED=... -DOUT=... -DFRAMES=N -DEVERY=K [-DACCEPT=ON] -P game.cmake
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../../goldcmp.cmake)
if(NOT EXISTS "${ROM}")
    message(FATAL_ERROR "no cartridge image at ${ROM}")
endif()
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${KIT} --no-gpu --deterministic --frames ${FRAMES} --frame-hash ${EVERY} "${ROM}"
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 300)
file(WRITE ${OUT}/log.txt "${out}${err}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the binary failed (${rc}); see ${OUT}/log.txt\n${err}")
endif()
# only the frame hashes and the run's counts (no real time, no header text)
string(REGEX MATCHALL "(frame [0-9]+ hash [^\n]*|run: instructions [^\n]*)" lines "${out}")
string(REPLACE ";" "\n" lines "${lines}")
golden_check("${lines}\n" "${EXPECTED}")
