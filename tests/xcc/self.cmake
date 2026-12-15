# SPDX-License-Identifier: GPL-3.0-or-later
# xcc builds xcc (#214's bootstrap, its fixed point): tools/xcc's C and its library (FILES) by the build's xcc
# into an image (OUT/xcc1.img), the image by cbcaot into an object linked with the runtime (OUT/xcc1, an xcc
# built by xcc), then that xcc on the same files (OUT/xcc2.img): the two images are the same bytes, or the test
# fails with the first offset they differ at. A compiler right about its own C gives the same words whoever
# compiled it.
# cmake -DXCC=... -DCBCAOT=... -DRT=libcbcaot_rt.a -DCC=... "-DFILES=a.c;b.c;..." -DOUT=dir -P self.cmake
cmake_minimum_required(VERSION 3.28)
file(MAKE_DIRECTORY ${OUT})
foreach(f xcc1.img xcc1.o xcc1 xcc2.img)
    file(REMOVE ${OUT}/${f})
endforeach()
execute_process(COMMAND ${XCC} --native --exe ${OUT}/xcc1.img ${FILES} ERROR_VARIABLE err RESULT_VARIABLE rc
    TIMEOUT 300)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the build's xcc on its own C ended with ${rc}:\n${err}")
endif()
execute_process(COMMAND ${CBCAOT} ${OUT}/xcc1.img OUTPUT_FILE ${OUT}/xcc1.o ERROR_VARIABLE err RESULT_VARIABLE rc
    TIMEOUT 300)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "cbcaot ended with ${rc} on ${OUT}/xcc1.img:\n${err}")
endif()
execute_process(COMMAND ${CC} ${OUT}/xcc1.o ${RT} -lm -pthread -o ${OUT}/xcc1
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "linking ${OUT}/xcc1.o with the runtime failed (${rc}):\n${out}${err}")
endif()
execute_process(COMMAND ${OUT}/xcc1 --native --exe ${OUT}/xcc2.img ${FILES} OUTPUT_VARIABLE out ERROR_VARIABLE err
    RESULT_VARIABLE rc TIMEOUT 900)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the xcc built by xcc on its own C ended with ${rc}:\n${out}${err}")
endif()
# cmp says the first byte they differ at (tools/cbcaot builds on unix hosts alone)
execute_process(COMMAND cmp ${OUT}/xcc1.img ${OUT}/xcc2.img OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
file(SIZE ${OUT}/xcc1.img sa)
file(SIZE ${OUT}/xcc2.img sb)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the image the xcc built by xcc made (${sb} bytes) is not the build's xcc's (${sa} bytes): "
        "${out}${err}")
endif()
message(STATUS "xcc built by xcc makes its own image again, the same ${sa} bytes")
