# SPDX-License-Identifier: GPL-3.0-or-later
# The kit's standard output must be EXPECT's bytes and its exit status STATUS (QEMU's, recorded).
# cmake -DKIT=... -DIMAGE=... -DEXPECT=<file> -DSTATUS=<n> -P outcmp.cmake
cmake_minimum_required(VERSION 3.28)
execute_process(COMMAND ${KIT} --no-gpu --deterministic --log 0 ${IMAGE}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
file(READ ${EXPECT} want)
if(NOT out STREQUAL want)
    message(FATAL_ERROR "the output differs from ${EXPECT}:\n[${out}]\nstderr: ${err}")
endif()
if(NOT rc EQUAL STATUS)
    message(FATAL_ERROR "the exit status is ${rc}, not ${STATUS}: ${err}")
endif()
