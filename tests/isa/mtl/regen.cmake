# SPDX-License-Identifier: GPL-3.0-or-later
# Regenerate src/isa/mtl/gen into the build tree and compare byte-for-byte.
#   cmake [-DMTLGEN=... -DARGS=... -DHDRS=...] -DOUT=... -DLIMITS=... -DREF=... -P regen.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE "${OUT}")
file(MAKE_DIRECTORY "${OUT}")

if(MTLGEN)
    execute_process(COMMAND "${MTLGEN}" ${ARGS} -o "${OUT}" "${HDRS}" RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "mtlgen failed (${rc})")
    endif()
endif()

if(LIMITS)
    execute_process(COMMAND ${CMAKE_COMMAND} "-DOUT_DIR=${OUT}" -P "${LIMITS}" RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "tools/mtlgen/limits.cmake failed (${rc})")
    endif()
endif()

file(GLOB generated RELATIVE "${OUT}" "${OUT}/*.lisp")
if(MTLGEN)
    file(GLOB committed RELATIVE "${REF}" "${REF}/*.lisp")
    list(SORT generated)
    list(SORT committed)
    if(NOT generated STREQUAL committed)
        message(FATAL_ERROR "generated files (${generated}) differ from committed (${committed})")
    endif()
endif()

foreach(f ${generated})
    execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files "${OUT}/${f}" "${REF}/${f}" RESULT_VARIABLE d)
    if(NOT d EQUAL 0)
        message(FATAL_ERROR "src/isa/mtl/gen/${f} is stale: diff ${OUT}/${f} ${REF}/${f}")
    endif()
endforeach()
