# SPDX-License-Identifier: GPL-3.0-or-later
# cmake/xcc.cmake and cmake/Compiler/XCC-C.cmake (tools/xcc/README.md, "CMake"): CMake configures tests/xcc/cmkxcc
# with xcc as its C compiler and Ninja builds it: the object is xcc's (its head line), C99 is -std=gnu99, the
# definition and the include directory reach it, and the dependency file names the header, so that a newer header
# builds the object again.
# cmake -DXCC=... -DSRC=<the source tree> -DOUT=<a directory> -DNINJA=<ninja> -P cmkxcc.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${OUT})
set(bad)
execute_process(COMMAND ${CMAKE_COMMAND} -S ${SRC}/tests/xcc/cmkxcc -B ${OUT} -G Ninja -DCMAKE_MAKE_PROGRAM=${NINJA}
        -DCMAKE_TOOLCHAIN_FILE=${SRC}/cmake/xcc.cmake -DXCC=${XCC} -DCMKXCC_SRC=${SRC}/tests/xcc
        -DCMAKE_BUILD_TYPE=RelWithDebInfo
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the configure with xcc gave ${rc}:\n${o}${e}")
endif()
execute_process(COMMAND ${NINJA} -C ${OUT} -v OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the build with xcc gave ${rc}:\n${o}${e}")
endif()
foreach(want "-std=gnu99" "-DCCLINE_A=5" "-MD -MT" "-O2 -DNDEBUG")
    string(FIND "${o}" "${want}" at)
    if(at EQUAL -1)
        string(APPEND bad "the compile line has no '${want}':\n${o}\n")
    endif()
endforeach()
file(GLOB_RECURSE obj ${OUT}/*ccline.c.o)
if(NOT obj)
    message(FATAL_ERROR "no object of ccline.c in ${OUT}:\n${o}")
endif()
file(READ ${obj} text)
string(FIND "${text}" "#pragma xcc object 1 x86_64-sysv march=x86-64\n" head)
string(FIND "${text}" "ccline_a = 5 ;" def)
if(NOT head EQUAL 0 OR def EQUAL -1)
    string(APPEND bad "the object ${obj} is not xcc's with CCLINE_A=5:\n${text}\n")
endif()
# the header newer: Ninja builds the object again, from the dependency file
execute_process(COMMAND ${NINJA} -C ${OUT} -t deps OUTPUT_VARIABLE d)
string(FIND "${d}" "inc/ccline.h" at)
if(at EQUAL -1)
    string(APPEND bad "Ninja's dependencies do not name inc/ccline.h:\n${d}\n")
endif()
# -DCMAKE_C_COMPILER=<an xcc> with no toolchain file: cmake/xccid.cmake before project() (here through
# CMAKE_PROJECT_INCLUDE_BEFORE, as for any project) makes CMake know xcc by its --version; its test of the compiler
# runs (its ABI test, into a static library, stands for the test of a working compiler), and the build makes the
# same object
set(plain ${OUT}-plain)
file(REMOVE_RECURSE ${plain})
execute_process(COMMAND ${CMAKE_COMMAND} -S ${SRC}/tests/xcc/cmkxcc -B ${plain} -G Ninja -DCMAKE_MAKE_PROGRAM=${NINJA}
        -DCMAKE_C_COMPILER=${XCC} -DCMAKE_PROJECT_INCLUDE_BEFORE=${SRC}/cmake/xccid.cmake
        -DCMKXCC_SRC=${SRC}/tests/xcc -DCMAKE_BUILD_TYPE=RelWithDebInfo
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    string(APPEND bad "the configure with -DCMAKE_C_COMPILER=xcc gave ${rc}:\n${o}${e}\n")
else()
    if(NOT o MATCHES "The C compiler identification is XCC" OR NOT o MATCHES "Detecting C compiler ABI info - done")
        string(APPEND bad "the configure with -DCMAKE_C_COMPILER=xcc did not know xcc, or did not test it:\n${o}\n")
    endif()
    execute_process(COMMAND ${NINJA} -C ${plain} OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    file(GLOB_RECURSE pobj ${plain}/*ccline.c.o)
    if(NOT rc EQUAL 0 OR NOT pobj)
        string(APPEND bad "the build with -DCMAKE_C_COMPILER=xcc gave ${rc}:\n${o}${e}\n")
    else()
        execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${obj} ${pobj} RESULT_VARIABLE same)
        if(NOT same EQUAL 0)
            string(APPEND bad "the objects of the toolchain file and of -DCMAKE_C_COMPILER are not the same\n")
        endif()
    endif()
endif()
if(bad)
    message(FATAL_ERROR "${bad}")
endif()
