# SPDX-License-Identifier: GPL-3.0-or-later
# A program with no parse of its own takes the settings' options (src/core/setting.lisp; settings.lisp is the
# program): --fs-root DIR reaches the platform wherever it stands among the program's own arguments, the
# environment's KIT_FS_ROOT sets nothing, and --fs-root with no value is refused in one line on stderr, nothing on
# stdout (the body not run), exit status 2.
# cmake -DCTIL=... -DCC=... -DRT=<resolute dir> -DINPUT="files" -DOUT=dir -P settings.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../prefix.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --emit ${OUT}/settings.c ${ctil_cache_args} ${ctil_prefix} ${INPUT}
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label
        -Wno-unused-parameter -Wno-unused-function -Wno-unused-but-set-variable ${cc_prefix} ${host_inc}
        ${OUT}/settings.c ${host_src} ${host_libs} -o ${OUT}/settings${host_exe}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the program failed (${rc}): ${err}${out}")
endif()
set(failed "")
# CASE: name | the arguments (a comma between them) | an environment variable or nothing | the line wanted
foreach(case "none|||fs-root: none"
             "given|--fs-root,${OUT}/root||fs-root: ${OUT}/root"
             "among the program's own|one,--fs-root,${OUT}/root,two||fs-root: ${OUT}/root"
             "the environment's is none||${prefix_env}_FS_ROOT=${OUT}/env|fs-root: none")
    string(REPLACE "|" ";" parts "${case}")
    list(GET parts 0 name)
    list(GET parts 1 args)
    list(GET parts 2 env)
    list(GET parts 3 want)
    string(REPLACE "," ";" args "${args}")
    execute_process(COMMAND ${CMAKE_COMMAND} -E env ${env} ${OUT}/settings${host_exe} ${args}
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
    if(NOT rc EQUAL 0 OR NOT out STREQUAL "${want}\n" OR NOT err STREQUAL "")
        string(APPEND failed "\n  ${name}: exit ${rc}, stdout [${out}] (wanted [${want}]), stderr [${err}]")
    endif()
    message("${name}: ${out}")
endforeach()
execute_process(COMMAND ${OUT}/settings${host_exe} one --fs-root
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
set(want "kit: --fs-root needs a value (DIR), and the command line ends after it\n")
if(NOT rc EQUAL 2 OR NOT out STREQUAL "" OR NOT err STREQUAL want)
    string(APPEND failed "\n  no value: exit ${rc} (wanted 2), stdout [${out}] (wanted none), stderr [${err}] (wanted [${want}])")
endif()
message("no value: exit ${rc}: ${err}")
if(failed)
    message(FATAL_ERROR "a program's settings:${failed}")
endif()
message("a program's settings: given, among its own arguments, none from the environment, a missing value refused")
