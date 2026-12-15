# SPDX-License-Identifier: GPL-3.0-or-later
# xcc built by xcc -o (L1, B9): tools/xcc's C (FILES) and its library into an executable with no system cc and no
# linker (the PATH names no directory). That xcc then links tests/xcc/process.c (PROG) to an executable that runs
# (its fork, exec of cbcaot, umask and chmod are the library's), and makes the same image of it as the build's xcc.
# cmake -DXCC=... -DLIBC=tools/xcc/libc -DCBCAOT=... "-DFILES=a;b" -DPROG=tests/xcc/process.c -DOUT=dir -P selfexe.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT}/dir)
execute_process(COMMAND ${CMAKE_COMMAND} -E env PATH=/nonexistent ${XCC} -o ${OUT}/xcc1
    "-DXCC_LIBC_DIR=\"${LIBC}\"" "-DXCC_CBCAOT=\"${CBCAOT}\"" ${FILES}
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc TIMEOUT 600)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "xcc -o of xcc's own C ended with ${rc}:\n${o}${e}")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E env PATH=/nonexistent ${OUT}/xcc1 -o ${OUT}/prog ${PROG}
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc TIMEOUT 600)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the xcc built by xcc -o, on ${PROG}, ended with ${rc}:\n${o}${e}")
endif()
execute_process(COMMAND ${OUT}/prog ${OUT}/dir OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc TIMEOUT 120)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "${OUT}/prog ended with ${rc}:\n${o}${e}")
endif()
foreach(x xcc xcc1)
    if(x STREQUAL "xcc")
        set(cc ${XCC})
    else()
        set(cc ${OUT}/xcc1)
    endif()
    execute_process(COMMAND ${cc} --native --exe ${OUT}/${x}.img ${PROG} ${LIBC}/start.c ${LIBC}/stdio.c
        ${LIBC}/sys.c ${LIBC}/malloc.c ${LIBC}/string.c ${LIBC}/ctype.c ${LIBC}/stdlib.c
        OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc TIMEOUT 600)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${cc} --native --exe of ${PROG} ended with ${rc}:\n${o}${e}")
    endif()
endforeach()
execute_process(COMMAND cmp ${OUT}/xcc.img ${OUT}/xcc1.img OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the image of the xcc built by xcc -o is not the build's xcc's: ${o}${e}")
endif()
