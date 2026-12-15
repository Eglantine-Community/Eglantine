# SPDX-License-Identifier: GPL-3.0-or-later
# bans.c, the driver table (bans.h) against stand-in devices, built with the C compiler and the
# warnings of the kit.
cmake_minimum_required(VERSION 3.28)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CC} -std=c99 -O2 -Wall -Wextra -Werror -I${RT}/vulkan ${T}/bans.c
        -o ${OUT}/bans
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "bans.c: ${err}")
endif()
execute_process(COMMAND ${OUT}/bans OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT out STREQUAL "bans ok\n")
    message(FATAL_ERROR "bans (${rc}): ${out} ${err}")
endif()
