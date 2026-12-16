# SPDX-License-Identifier: GPL-3.0-or-later
# The two caches of a test script that runs ctil or compiles the C it emits, which tests/CMakeLists.txt gives every
# such test (xspe_test_caches):
#   -DRUN_CACHE=<dir> -DRUN_CACHE_MAX=<MiB>  ctil's run cache (cmake/ctilcache.cmake, docs/ctil.md "The run cache");
#                                            -DRUN_CACHE=OFF: none (the build keeps no runs, or the test runs ctil
#                                            without one on purpose: it tests a cache itself)
#   -DCC_LAUNCHER=<launcher>                 the C compiler's launcher (cmake/ccache.cmake); empty: none
# Included by the script, it sets ctil_cache_args, which the script puts right after ctil's mode (ctil --eval
# ${ctil_cache_args} ..., ctil --emit OUT.c ${ctil_cache_args} ...: ctil reads --cache there and nowhere else), and
# gives:
#   xspe_runcache_quiet(<var>)  <var> without the lines ctil says about its run cache on stderr (a run taken from
#                               it, kept in it or not kept), for a script that compares what ctil prints on stderr
#   xspe_cc_build(<exe> FLAGS <flag>... SOURCES <file>... [LINK <arg>...])
#                               each source compiled alone through CC_LAUNCHER (ccache keeps the compilation of one
#                               source, never a compile and a link in one command), then CC links the objects and
#                               the LINK arguments (libraries, linker options) into <exe>; a -pthread in LINK
#                               compiles each source too, as it did in one command
#   xspe_files_from_out(<file> <dir> [REST <rest>])
#                               the files a ctil run printed on stdout (<file>: tests/isel/fileout.lisp's lines)
#                               written in <dir> by tests/fileout.c, built here through CC_LAUNCHER; with REST, what
#                               the run printed besides, as it printed it, in <rest>. ctil's run cache keeps no run
#                               that opens a file for writing, and keeps one that prints its files
#   xspe_printed_text(<file> <var>)
#                               <var>: what a run printed in <file> but the files (a failure's message)
# tools/ci/check-ctil-cache.py holds the tests to it: each test whose command runs ctil gives -DRUN_CACHE.
set(ctil_cache_args)
if(RUN_CACHE AND NOT RUN_CACHE STREQUAL "OFF")
    if(NOT IS_ABSOLUTE "${RUN_CACHE}")
        message(FATAL_ERROR "RUN_CACHE=${RUN_CACHE} is neither an absolute path nor OFF")
    endif()
    if(NOT RUN_CACHE_MAX MATCHES "^[0-9]+$")
        message(FATAL_ERROR "RUN_CACHE=${RUN_CACHE} with RUN_CACHE_MAX=${RUN_CACHE_MAX}, which is not a count of MiB "
            "from 0 (0: no limit)")
    endif()
    set(ctil_cache_args --cache ${RUN_CACHE} --cache-max ${RUN_CACHE_MAX})
endif()

function(xspe_runcache_quiet var)
    string(REGEX REPLACE
        "ctil: (the run cache had this run|this run is kept in the run cache|this run is not kept in the run cache): [^\n]*\n"
        "" v "${${var}}")
    set(${var} "${v}" PARENT_SCOPE)
endfunction()

function(xspe_cc_build exe)
    cmake_parse_arguments(PARSE_ARGV 1 cc "" "" "FLAGS;SOURCES;LINK")
    if(cc_UNPARSED_ARGUMENTS OR NOT cc_SOURCES)
        message(FATAL_ERROR "xspe_cc_build(${exe}): SOURCES is '${cc_SOURCES}', and '${cc_UNPARSED_ARGUMENTS}' "
            "follows none of FLAGS, SOURCES and LINK")
    endif()
    get_filename_component(dir "${exe}" DIRECTORY)
    get_filename_component(name "${exe}" NAME)
    set(objdir "${dir}/${name}.o.d")
    file(MAKE_DIRECTORY "${objdir}")
    set(flags ${cc_FLAGS})
    if("-pthread" IN_LIST cc_LINK)
        list(APPEND flags -pthread)
    endif()
    set(objs)
    foreach(src IN LISTS cc_SOURCES)
        # the folder's name in the object's: a test's generated C and a resolute's file may share a stem
        get_filename_component(sdir "${src}" DIRECTORY)
        get_filename_component(sdir "${sdir}" NAME)
        get_filename_component(stem "${src}" NAME_WE)
        set(obj "${objdir}/${sdir}_${stem}.o")
        if(obj IN_LIST objs)
            message(FATAL_ERROR "xspe_cc_build(${exe}): two sources make ${obj}, ${src} the second (SOURCES: ${cc_SOURCES})")
        endif()
        execute_process(COMMAND ${CC_LAUNCHER} ${CC} ${flags} -c "${src}" -o "${obj}"
            OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
        if(NOT rc EQUAL 0)
            message(FATAL_ERROR "compiling ${src} failed (${rc}): ${err}${out}")
        endif()
        list(APPEND objs "${obj}")
    endforeach()
    execute_process(COMMAND ${CC} ${objs} ${cc_LINK} -o "${exe}" OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "linking ${exe} failed (${rc}): ${err}${out}")
    endif()
endfunction()

function(xspe_files_from_out file dir)
    cmake_parse_arguments(PARSE_ARGV 2 fo "" "REST" "")
    if(fo_UNPARSED_ARGUMENTS)
        message(FATAL_ERROR "xspe_files_from_out(${file} ${dir}): '${fo_UNPARSED_ARGUMENTS}' follows no REST")
    endif()
    set(sfx)
    if(CMAKE_HOST_WIN32)
        set(sfx .exe)
    endif()
    set(tool ${dir}/.fileout/fileout${sfx})
    file(MAKE_DIRECTORY ${dir}/.fileout)
    xspe_cc_build(${tool} FLAGS -std=c99 -O2 -Wall -Wextra -Werror SOURCES ${CMAKE_CURRENT_FUNCTION_LIST_DIR}/fileout.c)
    execute_process(COMMAND ${tool} ${file} ${dir} ${fo_REST} OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${tool} ${file} ${dir} ${fo_REST} failed (${rc}): ${err}${out}")
    endif()
endfunction()

function(xspe_printed_text file var)
    file(STRINGS ${file} lines)
    list(FILTER lines EXCLUDE REGEX "^#xspe-file ")
    list(JOIN lines "\n" text)
    set(${var} "${text}" PARENT_SCOPE)
endfunction()
