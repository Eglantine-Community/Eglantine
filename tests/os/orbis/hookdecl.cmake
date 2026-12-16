# SPDX-License-Identifier: GPL-3.0-or-later
# The syntax check of the HLE declarations (orbis_hookdecl, vita_hookdecl, xsx_hookdecl): ctil reads and expands every file of
# the machine (--eval, no kit), then prints core's table of the declarations (hookdecl.lisp); the collector
# (tools/ipclist/ipclist.py --hle) reads the same forms without Lisp. A form ctil refuses fails here, with its
# file and line; each line of the collector must be in ctil's table.
# cmake -DCTIL=... -DPYTHON=... -DIPCLIST=... -DDIR=a;b "-DINPUT=a.lisp;..." -DOUT=<folder> -P hookdecl.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} OUTPUT_VARIABLE lisp ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil refused a declaration (${rc}): ${err}")
endif()
execute_process(COMMAND ${PYTHON} ${IPCLIST} --hle ${DIR} OUTPUT_VARIABLE py ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ipclist.py failed (${rc}): ${err}")
endif()
file(WRITE ${OUT}/hookdecl.lisp.got "${lisp}")
string(REGEX MATCHALL "DIFFER [^\n]*" differ "${lisp}")
if(differ)
    message(FATAL_ERROR "a check after the declarations failed: ${differ}")
endif()
file(WRITE ${OUT}/hookdecl.py.got "${py}")
string(REPLACE "\n" ";" lisp_lines "${lisp}")
string(REPLACE "\n" ";" py_lines "${py}")
list(REMOVE_ITEM lisp_lines "")
list(REMOVE_ITEM py_lines "")
set(missing ${py_lines})
list(REMOVE_ITEM missing ${lisp_lines})
list(LENGTH lisp_lines nl)
list(LENGTH py_lines np)
list(LENGTH missing nm)
if(nm GREATER 0)
    list(SUBLIST missing 0 20 first)
    string(REPLACE ";" "\n" first "${first}")
    message(FATAL_ERROR "${nm} of the collector's ${np} declarations are not in ctil's table, first:\n${first}\n"
        "diff ${OUT}/hookdecl.lisp.got ${OUT}/hookdecl.py.got")
endif()
math(EXPR macro "${nl} - ${np}")
message("PASS: ${nl} declarations, ${np} literal, ${macro} made by macros")
