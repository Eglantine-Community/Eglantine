# SPDX-License-Identifier: GPL-3.0-or-later
# Run ctil and compare what it prints (stdout, then stderr, then the exit
# status as "[exit N]") with a golden file; -DACCEPT=ON writes the file.
# cmake -DCTIL=... -DMODE="--eval" -DINPUT="a.lisp;b.lisp" -DEXPECTED=f.out
#       [-DSRC=<source tree>] [-DBIN=<build tree>] [-DACCEPT=ON] -P golden.cmake
# MODE is split as a shell command line ("--emit <file>.c" for lowering
# rejections); INPUT is a CMake list. -DRUN_CACHE, -DRUN_CACHE_MAX: ctil's run cache for --eval and --emit
# (tests/caches.cmake), whose lines on stderr are not compared.
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/goldcmp.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/caches.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../cmake/rsp.cmake)
separate_arguments(mode_args UNIX_COMMAND "${MODE}")
# the cache's options after the mode and its file (--emit <file>.c), where ctil reads them; --read takes none, and
# a test program run as CTIL (lib_hidgame_c) has no mode
set(mode "")
if(mode_args)
    list(GET mode_args 0 mode)
endif()
if(ctil_cache_args AND mode STREQUAL "--eval")
    list(INSERT mode_args 1 ${ctil_cache_args})
elseif(ctil_cache_args AND mode STREQUAL "--emit")
    list(APPEND mode_args ${ctil_cache_args})
endif()
get_filename_component(gname "${EXPECTED}" NAME)
if(GOT)
    set(gname "${GOT}")
endif()
if(BIN)
    set(rsp "${BIN}/tests/golden/${gname}.rsp")
else()
    set(rsp "${EXPECTED}.rsp")
endif()
xspe_write_rsp("${rsp}" ${INPUT})
execute_process(COMMAND ${CTIL} ${mode_args} "@${rsp}"
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
file(REMOVE "${rsp}")
xspe_runcache_quiet(err)
golden_check("${out}${err}[exit ${rc}]\n" "${EXPECTED}")
