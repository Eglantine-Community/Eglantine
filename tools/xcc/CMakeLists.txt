# SPDX-License-Identifier: GPL-3.0-or-later
# xcc: C source to the C bitcode of src/isa/cbc (tools/xcc/README.md). Built only
# with -DXSPE_BUILD_XCC=ON: tests use it to build a program without a toolchain.
set(xcc_srcs main.c pp.c parse.c lower.c util.c cpu.c ar.c)
# cpumodel.h: the tree's CPU cost models, which -march, -mtune and -mcpu name (cpumodel.cmake, #1895)
set(SRC ${PROJECT_SOURCE_DIR})
set(OUT ${CMAKE_CURRENT_BINARY_DIR}/gen/cpumodel.h)
set(OUT_LISP ${CMAKE_CURRENT_BINARY_DIR}/gen/cpumodel.lisp)
include(${CMAKE_CURRENT_SOURCE_DIR}/cpumodel.cmake)
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${XCC_CPUMODEL_INPUTS}
    ${CMAKE_CURRENT_SOURCE_DIR}/cpumodel.cmake ${PROJECT_SOURCE_DIR}/src/isa/x86/cost)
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
# a C compiler's command line on Linux defines __linux__ and __unix__ (main.c, C3)
if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    list(APPEND xcc_defs XCC_HOST_LINUX)
endif()
# and runs cbcaot --exec (L1), where tools/cbcaot is built (x86-64 with the unix resolute)
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64|amd64)$" AND XSPE_PLATFORM STREQUAL "unix" AND NOT WIN32)
    list(APPEND xcc_defs "XCC_CBCAOT=\"${CMAKE_BINARY_DIR}/tools/cbcaot/cbcaot\""
        "XCC_CBCAOT_A64=\"${CMAKE_BINARY_DIR}/tools/cbcaot/cbcaot_a64\"")
endif()
target_compile_definitions(${xcc_first} PRIVATE ${xcc_defs})
target_include_directories(${xcc_first} PRIVATE ${CMAKE_CURRENT_BINARY_DIR}/gen)
if(XSPE_TOOLS_CC STREQUAL "xcc")
    include(${PROJECT_SOURCE_DIR}/cmake/toolscc.cmake)
    list(TRANSFORM xcc_srcs PREPEND ${CMAKE_CURRENT_SOURCE_DIR}/)
    xspe_tools_cc_program(xcc xcc_cc SRCS ${xcc_srcs} DEFS ${xcc_defs} INCS ${CMAKE_CURRENT_BINARY_DIR}/gen)
endif()
# xcc in Lisp (src/, README.md "xcc in Lisp"): lowered to C by ctil and built beside the C xcc, which it
# replaces part by part; tests/xcc/lispcmp.cmake wants the same bytes of both
set(xccl_lisp)
foreach(f src/core/package.lisp src/core/types.lisp src/core/bits.lisp src/core/host.lisp src/core/console.lisp
        src/core/mem.lisp src/core/float.lisp src/lib/package.lisp src/lib/hosts.lisp src/run/package.lisp src/run/hosts.lisp
        tools/xcc/ebnf/package.lisp tools/xcc/ebnf/read.lisp tools/xcc/ebnf/first.lisp tools/xcc/ebnf/emit.lisp
        tools/xcc/src/package.lisp tools/xcc/src/text.lisp tools/xcc/src/str.lisp tools/xcc/src/target.lisp
        gen tools/xcc/src/cpu.lisp tools/xcc/src/ppdata.lisp tools/xcc/src/pp.lisp tools/xcc/src/ppexpr.lisp
        tools/xcc/src/ppdir.lisp tools/xcc/src/ar.lisp tools/xcc/src/ctype.lisp tools/xcc/src/ast.lisp
        tools/xcc/src/parse.lisp tools/xcc/src/pdecl.lisp tools/xcc/src/pwarn.lisp tools/xcc/src/lower.lisp
        tools/xcc/src/lobj.lisp tools/xcc/src/lreg.lisp tools/xcc/src/lexpr.lisp tools/xcc/src/linl.lisp
        tools/xcc/src/lstmt.lisp tools/xcc/src/lout.lisp tools/xcc/src/main.lisp)
    if(f STREQUAL "gen")
        list(APPEND xccl_lisp ${OUT_LISP})
    else()
        list(APPEND xccl_lisp ${PROJECT_SOURCE_DIR}/${f})
    endif()
endforeach()
# the host, as the C xcc's XCC_HOST_LINUX and __aarch64__ give it: build constants (main.lisp)
set(xccl_set)
if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    list(APPEND xccl_set --set xcc-host-linux=1)
endif()
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$")
    list(APPEND xccl_set --set xcc-host-aarch64=1)
endif()
set(xccl_rt ${PROJECT_SOURCE_DIR}/tools/ctil/resolute)
add_custom_command(OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/xccl.c
    COMMAND $<TARGET_FILE:ctil> ${xccl_set} --emit ${CMAKE_CURRENT_BINARY_DIR}/xccl.c --prefix xccl ${xccl_lisp}
    DEPENDS ctil ${xccl_lisp}
    COMMENT "ctil: xcc in Lisp to C"
    VERBATIM)
add_executable(xccl ${CMAKE_CURRENT_BINARY_DIR}/xccl.c ${xccl_rt}/unix/unix.c ${xccl_rt}/unix/media.c
    ${xccl_rt}/unix/oss.c)
set_target_properties(xccl PROPERTIES C_STANDARD 99 C_STANDARD_REQUIRED ON C_EXTENSIONS OFF)
target_compile_options(xccl PRIVATE -ffp-contract=off -w)
target_compile_definitions(xccl PRIVATE CTIL_PREFIX=xccl "CTIL_ENV_PREFIX=\"XCCL_\"")
target_include_directories(xccl PRIVATE ${xccl_rt}/common ${xccl_rt}/unix)
find_package(Threads REQUIRED)
target_link_libraries(xccl PRIVATE m Threads::Threads)
