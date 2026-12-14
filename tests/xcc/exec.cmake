# SPDX-License-Identifier: GPL-3.0-or-later
# xcc -o with cbcaot --exec (L1, src/rec/elfexe.lisp): the executable written with no linker and no C compiler
# (the PATH has none), a static ELF of x86-64 (no interpreter: its first program header is PT_PHDR, its second a
# PT_LOAD), run with arguments: what it prints and its status.
# cmake -DXCC=... -DSRC=tests/xcc/exec.c [-DSTART=tests/xcc/start.c] -DOUT=... -P exec.cmake
execute_process(COMMAND ${CMAKE_COMMAND} -E env PATH=/nonexistent ${XCC} -o ${OUT} ${SRC}
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "xcc -o ended with ${rc}:\n${o}${e}")
endif()
file(READ ${OUT} head LIMIT 124 HEX)
# e_ident, e_type 2 (ET_EXEC), e_machine 62; at 64 the first program header's type 6 (PT_PHDR), at 120 the
# second's 1 (PT_LOAD)
string(SUBSTRING "${head}" 0 8 magic)
string(SUBSTRING "${head}" 32 8 type)
string(SUBSTRING "${head}" 128 8 ph0)
string(SUBSTRING "${head}" 240 8 ph1)
if(NOT magic STREQUAL "7f454c46" OR NOT type STREQUAL "02003e00" OR NOT ph0 STREQUAL "06000000"
   OR NOT ph1 STREQUAL "01000000")
    message(FATAL_ERROR "${OUT} is not the static executable cbcaot writes: ${head}")
endif()
execute_process(COMMAND ${OUT} 9 30 OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
set(want "exec: 3 arguments, 9, sum/3 13, 1/argc 0.333\n")
if(NOT rc EQUAL 7 OR NOT o STREQUAL want OR NOT e STREQUAL "")
    message(FATAL_ERROR "${OUT} 9 30 ended with ${rc} (want 7), and printed:\n${o}${e}(want ${want})")
endif()
# the start (R3, tests/xcc/start.c): argument 0, the environment, a thread-local object, atexit and exit's status
if(START)
    execute_process(COMMAND ${CMAKE_COMMAND} -E env PATH=/nonexistent ${XCC} -o ${OUT}-start ${START}
        OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "xcc -o of ${START} ended with ${rc}:\n${o}${e}")
    endif()
    execute_process(COMMAND ${CMAKE_COMMAND} -E env HOME=/xcc-start-home --unset=XDG_XCC_START_NONE ${OUT}-start a b
        OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    get_filename_component(n ${OUT}-start NAME)
    string(CONCAT want "start: argv[0] ${n}, argc 3, HOME /xcc-start-home, XDG_XCC_START_NONE unset\n"
        "start: counter 42\nstart: atexit 2\nstart: atexit 1\n")
    if(NOT rc EQUAL 23 OR NOT o STREQUAL want OR NOT e STREQUAL "")
        message(FATAL_ERROR "${OUT}-start a b ended with ${rc} (want 23), and printed:\n${o}${e}(want ${want})")
    endif()
endif()
