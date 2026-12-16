# SPDX-License-Identifier: GPL-3.0-or-later
# check_c_source_compiles(<code> <var> [FAIL_REGEX <regex>...]) for tools/gui, which has no CMake modules of its
# own: cmake/switch.cmake includes CMake's CheckCSourceCompiles, and the GUI's reader of the CMake language finds
# this one first (tools/gui/README.md). As CMake's: <var> is 1 when the C compiler makes a program of <code> with
# CMAKE_REQUIRED_FLAGS, _DEFINITIONS, _INCLUDES, _LINK_OPTIONS and _LIBRARIES and its messages match no FAIL_REGEX,
# else empty, and the answer is cached. A library that is an imported target (PkgConfig::X) is refused by name: the
# reader keeps no target property that CMake code can read.
function(check_c_source_compiles code var)
    if(DEFINED CACHE{${var}})
        return()
    endif()
    cmake_parse_arguments(_cs "" "" "FAIL_REGEX" ${ARGN})
    separate_arguments(argv UNIX_COMMAND "${CMAKE_REQUIRED_FLAGS}")
    list(APPEND argv ${CMAKE_REQUIRED_DEFINITIONS})
    foreach(d ${CMAKE_REQUIRED_INCLUDES})
        list(APPEND argv -I${d})
    endforeach()
    file(WRITE ${CMAKE_BINARY_DIR}/gui/srccheck.c "${code}\n")
    list(APPEND argv ${CMAKE_BINARY_DIR}/gui/srccheck.c -o ${CMAKE_BINARY_DIR}/gui/srccheck ${CMAKE_REQUIRED_LINK_OPTIONS})
    foreach(l ${CMAKE_REQUIRED_LIBRARIES})
        if(l MATCHES "::")
            message(FATAL_ERROR "check_c_source_compiles(${var}): the library ${l} is an imported target, whose "
                "properties the GUI's reader does not keep for CMake code")
        elseif(l MATCHES "^-" OR l MATCHES "/")
            list(APPEND argv ${l})
        else()
            list(APPEND argv -l${l})
        endif()
    endforeach()
    execute_process(COMMAND ${CMAKE_C_COMPILER} ${argv} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    set(ok "")
    if(rc EQUAL 0)
        set(ok 1)
        foreach(rx ${_cs_FAIL_REGEX})
            if("${out}${err}" MATCHES "${rx}")
                set(ok "")
            endif()
        endforeach()
    endif()
    set(${var} "${ok}" CACHE INTERNAL "check_c_source_compiles(${var})")
endfunction()
