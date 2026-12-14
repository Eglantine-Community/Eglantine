# SPDX-License-Identifier: GPL-3.0-or-later
# xccid.cmake: CMake knows tools/xcc as a C compiler given by -DCMAKE_C_COMPILER=<an xcc> (tools/xcc/README.md,
# "CMake"). Included before project(). CMake knows a compiler by the macros of CMakeCCompilerId.c, and xcc defines
# none of another's (the maintainer's choice: no __GNUC__): when they name none, CMake asks each "vendor" of
# CMAKE_C_COMPILER_ID_VENDORS ([CMAKE45], CMakeDetermineCompilerId.cmake), and xcc --version names xcc. The id is
# XCC, and Compiler/XCC-C.cmake beside this file gives its flags.
list(APPEND CMAKE_C_COMPILER_ID_VENDORS XCC)
set(CMAKE_C_COMPILER_ID_VENDOR_FLAGS_XCC --version)
set(CMAKE_C_COMPILER_ID_VENDOR_REGEX_XCC "^xcc \\(xspe\\)")
list(APPEND CMAKE_MODULE_PATH ${CMAKE_CURRENT_LIST_DIR})
