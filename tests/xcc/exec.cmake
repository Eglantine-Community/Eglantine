# SPDX-License-Identifier: GPL-3.0-or-later
# xcc -o with cbcaot --exec (L1, src/rec/elfexe.lisp): the executable written with no linker and no C compiler
# (the PATH has none), a static ELF of x86-64 (no interpreter: its first program header is PT_PHDR, its second a
# PT_LOAD), run with arguments: what it prints and its status. With -DXCC_TARGET=aarch64-aapcs the same for AArch64
# (cbcaot_a64, N3 and N6), run by the command RUN (a list: tests/xcc/a64run-adb.sh SERIAL, qemu-aarch64), or with
# no RUN only made and its headers checked.
# cmake -DXCC=... -DSRC=tests/xcc/exec.c [-DSTART=tests/xcc/start.c] [-DDATAPAGE=tests/xcc/datapage.c]
#     [-DPOSIX=tests/xcc/process.c] [-DXCC_TARGET=aarch64-aapcs [-DRUN=...]] -DOUT=... -P exec.cmake
cmake_minimum_required(VERSION 3.28)
set(t)
set(machine 3e00)
if(XCC_TARGET)
    set(t -t ${XCC_TARGET})
    if(XCC_TARGET STREQUAL "aarch64-aapcs")
        set(machine b700)
    endif()
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E env PATH=/nonexistent ${XCC} ${t} -o ${OUT} ${SRC}
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "xcc ${t} -o ended with ${rc}:\n${o}${e}")
endif()
file(READ ${OUT} head LIMIT 124 HEX)
# e_ident, e_type 2 (ET_EXEC), e_machine 62 (183 for AArch64); at 64 the first program header's type 6 (PT_PHDR),
# at 120 the second's 1 (PT_LOAD)
string(SUBSTRING "${head}" 0 8 magic)
string(SUBSTRING "${head}" 32 8 type)
string(SUBSTRING "${head}" 128 8 ph0)
string(SUBSTRING "${head}" 240 8 ph1)
if(NOT magic STREQUAL "7f454c46" OR NOT type STREQUAL "0200${machine}" OR NOT ph0 STREQUAL "06000000"
   OR NOT ph1 STREQUAL "01000000")
    message(FATAL_ERROR "${OUT} is not the static executable cbcaot writes for ${XCC_TARGET}: ${head}")
endif()
if(XCC_TARGET STREQUAL "aarch64-aapcs" AND NOT RUN)
    return()
endif()
execute_process(COMMAND ${RUN} ${OUT} 9 30 OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
set(want "exec: 3 arguments, 9, sum/3 13, 1/argc 0.333\n")
if(NOT rc EQUAL 7 OR NOT o STREQUAL want OR NOT e STREQUAL "")
    message(FATAL_ERROR "${OUT} 9 30 ended with ${rc} (want 7), and printed:\n${o}${e}(want ${want})")
endif()
# the start (R3, tests/xcc/start.c): argument 0, the environment, a thread-local object, atexit and exit's status
if(START)
    execute_process(COMMAND ${CMAKE_COMMAND} -E env PATH=/nonexistent ${XCC} ${t} -o ${OUT}-start ${START}
        OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "xcc ${t} -o of ${START} ended with ${rc}:\n${o}${e}")
    endif()
    execute_process(COMMAND ${CMAKE_COMMAND} -E env HOME=/xcc-start-home --unset=XDG_XCC_START_NONE ${RUN} ${OUT}-start a b
        OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    get_filename_component(n ${OUT}-start NAME)
    string(CONCAT want "start: argv[0] ${n}, argc 3, HOME /xcc-start-home, XDG_XCC_START_NONE unset\n"
        "start: counter 42\nstart: atexit 2\nstart: atexit 1\n")
    if(NOT rc EQUAL 23 OR NOT o STREQUAL want OR NOT e STREQUAL "")
        message(FATAL_ERROR "${OUT}-start a b ended with ${rc} (want 23), and printed:\n${o}${e}(want ${want})")
    endif()
endif()
# the data from the page after the code (tests/xcc/datapage.c): its first object written, the code's pages executable
if(DATAPAGE)
    execute_process(COMMAND ${CMAKE_COMMAND} -E env PATH=/nonexistent ${XCC} ${t} -o ${OUT}-datapage ${DATAPAGE}
        OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "xcc ${t} -o of ${DATAPAGE} ended with ${rc}:\n${o}${e}")
    endif()
    execute_process(COMMAND ${RUN} ${OUT}-datapage OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    set(want "datapage: 43 42\n")
    if(NOT rc EQUAL 0 OR NOT o STREQUAL want OR NOT e STREQUAL "")
        message(FATAL_ERROR "${OUT}-datapage ended with ${rc} (want 0), and printed:\n${o}${e}(want ${want})")
    endif()
endif()
# the calls of a process (B3 to B9, tests/xcc/process.c): in a directory of its own, which it lists
if(POSIX)
    execute_process(COMMAND ${CMAKE_COMMAND} -E env PATH=/nonexistent ${XCC} -o ${OUT}-posix ${POSIX}
        OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "xcc -o of ${POSIX} ended with ${rc}:\n${o}${e}")
    endif()
    file(REMOVE_RECURSE ${OUT}-posix.d)
    file(MAKE_DIRECTORY ${OUT}-posix.d)
    execute_process(COMMAND ${OUT}-posix ${OUT}-posix.d WORKING_DIRECTORY ${OUT}-posix.d
        OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    string(CONCAT want "strdup posix abc\n" "fseeko 4 5\n"
        "pthread lock 0 trylock EBUSY unlock 0 signal 0 create EAGAIN\n" "signal member 1 got 10 same 1\n"
        "fork poll 1 read exited 1 status 5 atfork 11\n" "kill signaled 1 signal 15\n"
        "stat size 10 reg 1 dir found 1 touch 0 cpus 1 alarm 0\n" "getcwd here 1 erange 1 einval 1\n"
        "sigsetjmp 1\n")
    set(want_e "xcc libc: pthread_create: the bitcode starts no thread (tools/xcc/README.md, B3): EAGAIN\n")
    if(NOT rc EQUAL 0 OR NOT o STREQUAL want OR NOT e STREQUAL want_e)
        message(FATAL_ERROR "${OUT}-posix ended with ${rc} (want 0), and printed:\n${o}${e}(want ${want}${want_e})")
    endif()
endif()
