# SPDX-License-Identifier: GPL-3.0-or-later
# Stage 3 of #214: ctil's C and tools/xcc/libc built by xcc into one program
# (EXE, xcc --exe), run by the kit of XSPE_MACHINE=cbc, lower the same Lisp
# files (INPUT) to C as the ctil the build's C compiler made (CTIL): the two
# outputs are byte-identical, or the test fails with their sizes and the first
# lines that differ. Both runs' outputs are left in OUT.
# cmake -DCTIL=... -DKIT=... -DEXE=... -DOUT=dir "-DINPUT=a.lisp;b.lisp" -P stage3.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --emit ${OUT}/stage2.c ${ctil_cache_args} --prefix kit ${INPUT}
    RESULT_VARIABLE rc2 OUTPUT_VARIABLE out2 ERROR_VARIABLE err2 TIMEOUT 600)
if(NOT rc2 EQUAL 0)
    message(FATAL_ERROR "ctil (the C compiler's) ended with ${rc2}:\n${out2}${err2}")
endif()
execute_process(COMMAND ${KIT} --deterministic --log 0 ${EXE} -- --emit ${OUT}/stage3.c --prefix kit ${INPUT}
    RESULT_VARIABLE rc3 OUTPUT_VARIABLE out3 ERROR_VARIABLE err3 TIMEOUT 1200)
if(NOT rc3 EQUAL 0)
    message(FATAL_ERROR "ctil (xcc's, on the kit) ended with ${rc3}:\n${out3}${err3}")
endif()
file(SIZE ${OUT}/stage2.c n2)
file(SIZE ${OUT}/stage3.c n3)
execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/stage2.c ${OUT}/stage3.c RESULT_VARIABLE same)
if(NOT same EQUAL 0)
    message(FATAL_ERROR "stage 3 differs: ${OUT}/stage2.c has ${n2} bytes, ${OUT}/stage3.c ${n3}")
endif()
message(STATUS "stage 3: ${n3} bytes of C, the same from both")
