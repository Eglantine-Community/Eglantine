# SPDX-License-Identifier: GPL-3.0-or-later
# The IPC declarations collected without Lisp (tools/ipclist/ipclist.py --sizes on src/os/horizon) against the
# compile-time table that ctil makes from them (ipclist.lisp): each command, its raw sizes, the same. With
# -DMODE=--ctr-sizes, the 3DS's (tests/sys/ctr/ipclist.lisp): each command, its header's word counts; with
# -DMODE=--hooks, the nn hooks (tests/sys/nx/hooklist.lisp). DIR may be a list.
# cmake -DCTIL=... -DPYTHON=... -DIPCLIST=... -DDIR=... "-DINPUT=a.lisp;..." -DOUT=<folder> [-DMODE=...] -P ipclist.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
if(NOT MODE)
    set(MODE --sizes)
endif()
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} OUTPUT_VARIABLE lisp ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${PYTHON} ${IPCLIST} ${MODE} ${DIR} OUTPUT_VARIABLE py ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ipclist.py failed (${rc}): ${err}")
endif()
if(NOT lisp STREQUAL py)
    file(WRITE ${OUT}/ipclist.lisp.got "${lisp}")
    file(WRITE ${OUT}/ipclist.py.got "${py}")
    message(FATAL_ERROR "the Lisp table and ipclist.py disagree: diff ${OUT}/ipclist.lisp.got ${OUT}/ipclist.py.got")
endif()
string(REGEX MATCHALL "\n" n "${lisp}")
list(LENGTH n count)
message("PASS: ${count} commands")
