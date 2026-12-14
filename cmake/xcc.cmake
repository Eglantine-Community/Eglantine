# SPDX-License-Identifier: GPL-3.0-or-later
# xcc.cmake: a toolchain file that makes tools/xcc the C compiler of a CMake build (tools/xcc/README.md, "CMake"),
# the maintainer's choice of a compiler module for xcc over the macros of another compiler.
#   cmake -S SRC -B OUT -DCMAKE_TOOLCHAIN_FILE=<this tree>/cmake/xcc.cmake -DXCC=<an xcc>
# The other way, -DCMAKE_C_COMPILER=<an xcc>, needs cmake/xccid.cmake before project() (xspe's CMakeLists.txt has it;
# another project takes it by -DCMAKE_PROJECT_INCLUDE_BEFORE). Here the compiler is given as forced, with its id XCC,
# and Compiler/XCC-C.cmake (beside this file) says what its flags, its versions of C and its try_compile are.
if(NOT XCC)
    message(FATAL_ERROR "cmake/xcc.cmake: give -DXCC=<the path of an xcc>")
endif()
set(CMAKE_C_COMPILER ${XCC})
set(CMAKE_C_COMPILER_ID XCC)
set(CMAKE_C_COMPILER_ID_RUN TRUE)
set(CMAKE_C_COMPILER_FORCED TRUE)
set(CMAKE_C_COMPILER_WORKS TRUE)
set(CMAKE_C_COMPILER_VERSION 0)
set(CMAKE_TRY_COMPILE_PLATFORM_VARIABLES XCC)
list(APPEND CMAKE_MODULE_PATH ${CMAKE_CURRENT_LIST_DIR})
