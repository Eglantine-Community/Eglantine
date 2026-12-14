# SPDX-License-Identifier: GPL-3.0-or-later
# xcc: C source to the C bitcode of src/isa/cbc (tools/xcc/README.md). Built only
# with -DXSPE_BUILD_XCC=ON: tests use it to build a program without a toolchain.
set(xcc_srcs main.c pp.c parse.c lower.c util.c cpu.c ar.c)
# XSPE_TOOLS_CC=xcc (cmake/kitcc.cmake): the build's C compiler makes xcc_cc, and xcc_cc the xcc every other
# step runs (cmake/toolscc.cmake), the bootstrap's second stage
if(XSPE_TOOLS_CC STREQUAL "xcc")
    set(xcc_first xcc_cc)
else()
    set(xcc_first xcc)
endif()
add_executable(${xcc_first} ${xcc_srcs})
set_target_properties(${xcc_first} PROPERTIES C_STANDARD 99 C_STANDARD_REQUIRED ON C_EXTENSIONS OFF)
target_compile_options(${xcc_first} PRIVATE -Wall -Wextra -Wno-unused-parameter)
# the link adds xcc's C library from here (README.md, "The link")
set(xcc_defs "XCC_LIBC_DIR=\"${CMAKE_CURRENT_SOURCE_DIR}/libc\"")
# and runs cbcaot --exec (L1), where tools/cbcaot is built (x86-64 with the unix resolute)
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64|amd64)$" AND XSPE_PLATFORM STREQUAL "unix" AND NOT WIN32)
    list(APPEND xcc_defs "XCC_CBCAOT=\"${CMAKE_BINARY_DIR}/tools/cbcaot/cbcaot\"")
endif()
target_compile_definitions(${xcc_first} PRIVATE ${xcc_defs})
if(XSPE_TOOLS_CC STREQUAL "xcc")
    include(${PROJECT_SOURCE_DIR}/cmake/toolscc.cmake)
    list(TRANSFORM xcc_srcs PREPEND ${CMAKE_CURRENT_SOURCE_DIR}/)
    xspe_tools_cc_program(xcc xcc_cc SRCS ${xcc_srcs} DEFS ${xcc_defs})
endif()
