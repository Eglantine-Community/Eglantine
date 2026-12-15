# SPDX-License-Identifier: GPL-3.0-or-later
# gpupick.c: the GPU a run opens (tools/ctil/resolute/vulkan/gpupick.h) among stand-in devices, built with the
# warnings of the kit; no device is opened.
cmake_minimum_required(VERSION 3.28)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CC} -std=c99 -O2 -Wall -Wextra -Werror -I${RT}/vulkan ${T}/gpupick.c -o ${OUT}/gpupick
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "gpupick.c: ${err}")
endif()
execute_process(COMMAND ${OUT}/gpupick OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
message("${out}${err}")
if(NOT rc EQUAL 0 OR out MATCHES "FAIL")
    message(FATAL_ERROR "gpupick (${rc}): the pick differs")
endif()
