# SPDX-License-Identifier: GPL-3.0-or-later
# One case of XSPE_KIT_CC's or XSPE_TOOLS_CC's check (cmake/kitcc.cmake, run as a script with the -D values ARGS
# gives): with EXPECT it must stop and say each of EXPECT's |-separated pieces (white space as one blank, since
# CMake wraps an error's lines); without EXPECT it must take the value.
# cmake -DSCRIPT=<cmake/kitcc.cmake> "-DARGS=-DXSPE_KIT_CC=foo|-DCOMPILER=cc|..." [-DEXPECT=text|text]
#       -P kitcc_refuse.cmake
cmake_minimum_required(VERSION 3.28)
string(REPLACE "|" ";" args "${ARGS}")
execute_process(COMMAND ${CMAKE_COMMAND} ${args} -P ${SCRIPT} RESULT_VARIABLE rc OUTPUT_VARIABLE out
    ERROR_VARIABLE err)
string(REGEX REPLACE "[ \t\n]+" " " said "${err}")
if(NOT EXPECT)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${args} was refused, and is to be taken:\n${err}")
    endif()
    return()
endif()
if(rc EQUAL 0)
    message(FATAL_ERROR "${args} was taken, and is to be refused with \"${EXPECT}\":\n${out}${err}")
endif()
string(REPLACE "|" ";" pieces "${EXPECT}")
foreach(p ${pieces})
    string(FIND "${said}" "${p}" at)
    if(at EQUAL -1)
        message(FATAL_ERROR "${args} was refused without saying \"${p}\":\n${err}")
    endif()
endforeach()
