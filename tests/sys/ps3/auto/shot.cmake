# SPDX-License-Identifier: GPL-3.0-or-later
# One ps3autotests rsx program drawn by the emulator binary on its GPU host (any XSPE_GPU: the software
# rasterizer, Vulkan...), headless at 480 lines, its last frame (--shot) against the frame the console drew,
# <name>.expected.png: no channel more than TOL apart (1: the float-to-unorm conversions and interpolation
# [VKSPEC] lets a device round either way). ppmdiff (tests/present/ppmdiff.c) compares; the PNG is read by
# netpbm's pngtopnm: without it the test prints "SKIP: ". The log is OUT/log.txt, the frames OUT/shot.ppm and
# OUT/expected.ppm, the pixels apart OUT/diff.ppm.
# ENV, the environment the loader reads (VK_DRIVER_FILES=...); SETTINGS, the kit's settings' options (--vk-device 0).
# cmake -DKIT=<binary> -DELF=<program> -DOUT=<dir> -DCC=... -DPPMDIFF_C=<ppmdiff.c> [-DTOL=1] [-DENV="K=V;..."]
#       [-DSETTINGS="--option;value;..."] -P shot.cmake
cmake_minimum_required(VERSION 3.28)
if(NOT TOL)
    set(TOL 1)
endif()
string(REGEX REPLACE "\\.ppu\\.(elf|self)$" ".expected.png" png ${ELF})
find_program(pngtopnm pngtopnm)
if(NOT pngtopnm)
    message("SKIP: no pngtopnm (netpbm) to read ${png}")
    return()
endif()
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CC} -O2 ${PPMDIFF_C} -o ${OUT}/ppmdiff RESULT_VARIABLE rc ERROR_VARIABLE err)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling ppmdiff failed: ${err}")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E env ${ENV} ${KIT} --headless --deterministic --frames 3 --video-resolution 480
        --shot ${SETTINGS} ${ELF}
    WORKING_DIRECTORY ${OUT} OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 900)
file(WRITE ${OUT}/log.txt "${out}${err}")
if(NOT rc EQUAL 0 OR NOT EXISTS ${OUT}/kit-shot.ppm)
    message(FATAL_ERROR "the run failed (${rc}) or shot nothing; see ${OUT}/log.txt")
endif()
file(RENAME ${OUT}/kit-shot.ppm ${OUT}/shot.ppm)
execute_process(COMMAND ${pngtopnm} ${png} OUTPUT_FILE ${OUT}/expected.ppm RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "pngtopnm could not read ${png}")
endif()
execute_process(COMMAND ${OUT}/ppmdiff ${OUT}/shot.ppm ${OUT}/expected.ppm ${TOL} 16 ${OUT}/diff.ppm
    OUTPUT_VARIABLE dout RESULT_VARIABLE rc)
message("against the console's frame: ${dout}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the frame differs from the console's by more than ${TOL} (see ${OUT}/diff.ppm)")
endif()
