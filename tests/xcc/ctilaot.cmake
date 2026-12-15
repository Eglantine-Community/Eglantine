# SPDX-License-Identifier: GPL-3.0-or-later
# ctil built by xcc only (#967, L1): the ctil target's C (SRCS, with DEFS and INCS) by xcc -o into the executable
# OUT. xcc's link adds its own C library (tools/xcc/libc) and runs cbcaot --exec, which writes the executable with
# no system linker: the step runs with a PATH that names no directory, so that no system cc can take part. Its
# failure stops it with its status and what it said.
# cmake -DXCC=... "-DDEFS=a;b" "-DINCS=a;b" "-DSRCS=a;b" -DOUT=file -P ctilaot.cmake
cmake_minimum_required(VERSION 3.28)
set(args)
foreach(d ${DEFS})
    list(APPEND args "-D${d}")
endforeach()
foreach(i ${INCS})
    list(APPEND args "-I${i}")
endforeach()
execute_process(COMMAND ${CMAKE_COMMAND} -E env PATH=/nonexistent ${XCC} -o ${OUT} ${args} ${SRCS}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "xcc -o of ctil's C ended with ${rc}:\n${out}${err}")
endif()
