# SPDX-License-Identifier: GPL-3.0-or-later
# The C compiler of the building machine, for what runs during the build (docs/ctil.md, "Cross builds"): in a
# native build it is the build's own (CMAKE_C_COMPILER). In a cross build (CMAKE_CROSSCOMPILING) the build's
# compiler makes programs for the target, which this machine cannot run, so XSPE_BUILD_CC is the first of:
#
#   -DXSPE_BUILD_CC=<program>      given
#   $CC_FOR_BUILD, $HOSTCC         the environment, as tools/dist/dist.sh and tools/gui/Makefile take them
#   cc, gcc, clang                 on the PATH (never the sysroot's: NO_CMAKE_FIND_ROOT_PATH)
#
# Sets xspe_build_cc: the compiler as a list (the program, then the arguments a value gives, as in
# CC_FOR_BUILD="zig cc" or -DXSPE_BUILD_CC="zig cc").
include_guard(GLOBAL)
if(NOT CMAKE_CROSSCOMPILING)
    set(xspe_build_cc ${CMAKE_C_COMPILER})
    return()
endif()
set(XSPE_BUILD_CC "" CACHE STRING
    "cross builds: the C compiler of the building machine (else CC_FOR_BUILD, HOSTCC, cc, gcc or clang)")
# a given value is split as the environment's are: -DXSPE_BUILD_CC="zig cc" is the program zig and its argument cc
separate_arguments(xspe_build_cc UNIX_COMMAND "${XSPE_BUILD_CC}")
set(xspe_build_cc_from "XSPE_BUILD_CC")
foreach(var CC_FOR_BUILD HOSTCC)
    if(NOT xspe_build_cc AND NOT "$ENV{${var}}" STREQUAL "")
        separate_arguments(xspe_build_cc UNIX_COMMAND "$ENV{${var}}")
        set(xspe_build_cc_from "\$${var}")
    endif()
endforeach()
if(NOT xspe_build_cc)
    find_program(XSPE_BUILD_CC_PROGRAM NAMES cc gcc clang NO_CMAKE_FIND_ROOT_PATH)
    if(NOT XSPE_BUILD_CC_PROGRAM)
        message(FATAL_ERROR "a cross build runs ctil on this machine, which has no C compiler: set CC_FOR_BUILD "
            "or -DXSPE_BUILD_CC (cc, gcc or clang), or give a ctil of this machine with -DXSPE_HOST_CTIL")
    endif()
    set(xspe_build_cc ${XSPE_BUILD_CC_PROGRAM})
    set(xspe_build_cc_from "the PATH")
endif()
list(JOIN xspe_build_cc " " xspe_build_cc_text)
message(STATUS "Cross build: the building machine's C compiler is ${xspe_build_cc_text} (${xspe_build_cc_from})")
