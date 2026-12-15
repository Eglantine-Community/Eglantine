# SPDX-License-Identifier: GPL-3.0-or-later
# isel_searchcache: PAIR-SEARCH (src/isel/front.lisp) through a search cache of its own: searched once
# with the folder empty, read back after, one entry kept; nothing kept with the setting search-cache empty
# (OFF); plans that do not read back as they print refused (a table, an uninterned symbol). tests/isel/searchcache.lisp says what each run prints.
# cmake -DCTIL=<ctil> "-DINPUT=files..." -DOUT=<dir> -P searchcache.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT}/cache)
set(report "")
# one evaluation of the inputs and the files ARGN with the cache folder DIR: its output, [exit N], the
# entries kept
function(run dir)
    execute_process(COMMAND ${CTIL} --set "search-cache=${dir}" --eval ${INPUT} ${ARGN} OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
    file(GLOB kept ${OUT}/cache/*)
    list(LENGTH kept n)
    set(report "${report}${out}${err}[exit ${rc}] entries kept: ${n}\n" PARENT_SCOPE)
endfunction()
run(${OUT}/cache)
run(${OUT}/cache)
run("")
run(${OUT}/cache ${TEST}/searchcache-table.lisp)
run(${OUT}/cache ${TEST}/searchcache-symbol.lisp)
set(line "the plans the same; a list held twice one list")
set(want "toy: searched 1; ${line}\n[exit 0] entries kept: 1\ntoy: searched 0; ${line}\n[exit 0] entries kept: 1
toy: searched 1; ${line}\n[exit 0] entries kept: 1\ntoy: searched 0; ${line}\n")
string(FIND "${report}" "${want}" at)
if(NOT at EQUAL 0
   OR NOT report MATCHES "has no printed form that ctil reads back.*\\[exit 1\\] entries kept: 1\ntoy: searched 0; [^\n]*\n.*the uninterned symbol plans do not read back as they print.*\\[exit 1\\] entries kept: 1\n$")
    message(FATAL_ERROR "isel_searchcache:\n${report}\nnot:\n${want}then a table refused by ctil's printer and an uninterned symbol by the round trip, each exit 1, 1 entry kept")
endif()
# Verify search-cache digest is independent of the search-cache directory path itself
file(GLOB cached_lisp "${OUT}/cache/*.lisp")
list(LENGTH cached_lisp nc)
if(NOT nc EQUAL 1)
    message(FATAL_ERROR "isel_searchcache: expected 1 cached file, got ${nc}")
endif()
file(MAKE_DIRECTORY "${OUT}/cache2")
file(COPY ${cached_lisp} DESTINATION "${OUT}/cache2")
execute_process(COMMAND ${CTIL} --set "search-cache=${OUT}/cache2" --eval ${INPUT}
    OUTPUT_VARIABLE out2 ERROR_VARIABLE err2 RESULT_VARIABLE rc2)
file(GLOB kept2 "${OUT}/cache2/*.lisp")
list(LENGTH kept2 nk2)
if(NOT rc2 EQUAL 0 OR NOT out2 MATCHES "toy: searched 0;" OR NOT nk2 EQUAL 1)
    message(FATAL_ERROR "isel_searchcache: cache2 path miss (rc=${rc2}, nk=${nk2}):\n${out2}${err2}")
endif()
set(report "${report}cache2 path-independent hit: searched 0, entries kept: ${nk2}\n")
message("${report}")
