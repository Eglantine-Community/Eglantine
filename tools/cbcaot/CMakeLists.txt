# SPDX-License-Identifier: GPL-3.0-or-later
# cbcaot: a C bitcode program ahead of time (src/rec/aot.lisp): IMAGE, made by xcc --native --exe, to an ELF
# object of the cbcx86 pair's blocks. The runtime an object links with (runtime.lisp, runtime.c), lowered in
# the native memory mode (XSPE_CBC_NATIVE, CTIL_WMEM_NATIVE): cbcaot_rt with its main and the resolute, for an
# image with an entry; cbcaot_lib with the resolute and no main (CTIL_NO_MAIN), for a host program (a kit)
# that enters an image without one through its thunks. The runtime's C takes a prefix of its own, aot, so
# that a kit's own names (kit_rec_step, kit_state) and its resolute's stay apart from the runtime's. The
# object calls by SysV: x86-64 hosts with the unix resolute only. Built with tools/xcc (-DXSPE_BUILD_XCC=ON).
# cbcaot_a64 is the same translator with the A64 host's recompiler (the cbc guest layer, aota64.lisp): run here, it
# writes AArch64 objects and executables for Linux and Android, with the runtime cbcaot_exe_a64, which an
# AArch64 C compiler that links static executables builds (XSPE_XCC_A64_CC; tools/xcc/README.md, N3 and N6).
if(NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64|amd64)$" OR NOT XSPE_PLATFORM STREQUAL "unix" OR WIN32)
    return()
endif()
set(cbcaot_gen ${CMAKE_CURRENT_BINARY_DIR})
configure_file(model.lisp.in ${cbcaot_gen}/model.lisp @ONLY)
# cbcaot_exe, the runtime that cbcaot --exec copies into each executable (src/rec/elfexe.lisp)
set(cbcaot_exe_path ${cbcaot_gen}/cbcaot_exe)
configure_file(exepath.lisp.in ${cbcaot_gen}/exepath.lisp @ONLY)
set(cbcaot_base ${XSPE_CORE} ${cbcaot_gen}/model.lisp ${PROJECT_SOURCE_DIR}/src/lib/package.lisp
    ${PROJECT_SOURCE_DIR}/src/lib/hosts.lisp ${PROJECT_SOURCE_DIR}/src/run/package.lisp
    ${PROJECT_SOURCE_DIR}/src/run/hosts.lisp ${XSPE_CBC})
set(cbcaot_lisp ${cbcaot_base} ${XSPE_X86} ${XSPE_ISEL_CORE} ${XSPE_ISEL_X86} ${XSPE_ISEL_CBCX86})
foreach(f package regmap)
    list(APPEND cbcaot_lisp ${PROJECT_SOURCE_DIR}/src/rec/${f}.lisp)
endforeach()
xspe_rec_auto_regmap(cbcaot_lisp "${cbcaot_gen}" cbc x86)
foreach(f hosts emit emitx86 vec space gen genx86 block lcode guest place)
    list(APPEND cbcaot_lisp ${PROJECT_SOURCE_DIR}/src/rec/${f}.lisp)
endforeach()
xspe_rec_auto_guest(cbcaot_lisp "${cbcaot_gen}" cbc x86)
foreach(f elfout elfexe aot aotx86)
    list(APPEND cbcaot_lisp ${PROJECT_SOURCE_DIR}/src/rec/${f}.lisp)
endforeach()
list(APPEND cbcaot_lisp ${cbcaot_gen}/exepath.lisp ${CMAKE_CURRENT_SOURCE_DIR}/main.lisp)
# cbcaot_a64: the A64 host's layer in the x86 one's place (src/rec/files.cmake's order for XSPE_HOST=a64)
set(cbcaot_exe_path ${cbcaot_gen}/cbcaot_exe_a64)
configure_file(exepath.lisp.in ${cbcaot_gen}/exepath-a64.lisp @ONLY)
# the plans: the cbc guest layer for any host (src/isel/guest-cbc.lisp; src/rec/guest.lisp's REC-HOST-TILINGS), no pair file
set(cbcaot_a64_lisp ${cbcaot_base} ${XSPE_A64} ${XSPE_ISEL_CORE} ${XSPE_ISEL_A64} ${PROJECT_SOURCE_DIR}/src/isel/guest-cbc.lisp)
foreach(f package regmap)
    list(APPEND cbcaot_a64_lisp ${PROJECT_SOURCE_DIR}/src/rec/${f}.lisp)
endforeach()
xspe_rec_auto_regmap(cbcaot_a64_lisp "${cbcaot_gen}" cbc a64)
foreach(f hosts emit emita64 veca64 spacea64 gen gena64 block lcode guest)
    list(APPEND cbcaot_a64_lisp ${PROJECT_SOURCE_DIR}/src/rec/${f}.lisp)
endforeach()
xspe_rec_auto_guest(cbcaot_a64_lisp "${cbcaot_gen}" cbc a64)
foreach(f elfout elfexe aot aota64)
    list(APPEND cbcaot_a64_lisp ${PROJECT_SOURCE_DIR}/src/rec/${f}.lisp)
endforeach()
list(APPEND cbcaot_a64_lisp ${cbcaot_gen}/exepath-a64.lisp ${CMAKE_CURRENT_SOURCE_DIR}/main.lisp)
set(cbcaot_lib_lisp ${cbcaot_base} ${CMAKE_CURRENT_SOURCE_DIR}/runtime.lisp)
set(cbcaot_rt_lisp ${cbcaot_lib_lisp} ${CMAKE_CURRENT_SOURCE_DIR}/runtime-main.lisp)
# the runtime's prefix (aot.lisp names its step aot_rec_step)
set(cbcaot_prefix_cbcaot ${XSPE_PREFIX})
set(cbcaot_prefix_cbcaot_a64 ${XSPE_PREFIX})
set(cbcaot_prefix_cbcaot_rt aot)
set(cbcaot_prefix_cbcaot_lib aot)
# with XSPE_TOOLS_CC=xcc, ctil is made by xcc through cbcaot: ctil2, the same program by the build's C compiler,
# lowers cbcaot and its runtimes (tools/ctil/CMakeLists.txt)
if(XSPE_TOOLS_CC STREQUAL "xcc")
    set(cbcaot_ctil ctil2)
else()
    set(cbcaot_ctil ctil)
endif()
foreach(t cbcaot cbcaot_a64 cbcaot_rt cbcaot_lib)
    add_custom_command(OUTPUT ${cbcaot_gen}/${t}.c
        COMMAND $<TARGET_FILE:${cbcaot_ctil}> @${xspe_ctilw_rsp} --emit ${cbcaot_gen}/${t}.c ${xspe_ctil_cache_args}
            --prefix ${cbcaot_prefix_${t}} ${${t}_lisp}
        DEPENDS ${cbcaot_ctil} ${xspe_ctilw_rsp} ${${t}_lisp} ${PROJECT_SOURCE_DIR}/tools/ctil/lisp/prelude.lisp
        COMMENT "ctil: ${t} to C"
        VERBATIM)
endforeach()
add_executable(cbcaot ${cbcaot_gen}/cbcaot.c ${xspe_rt}/unix/unix.c ${xspe_rt}/unix/media.c ${xspe_rt}/unix/oss.c)
add_executable(cbcaot_a64 ${cbcaot_gen}/cbcaot_a64.c ${xspe_rt}/unix/unix.c ${xspe_rt}/unix/media.c ${xspe_rt}/unix/oss.c)
add_library(cbcaot_rt STATIC ${cbcaot_gen}/cbcaot_rt.c runtime.c ${xspe_rt}/unix/unix.c ${xspe_rt}/unix/media.c ${xspe_rt}/unix/oss.c)
add_library(cbcaot_lib STATIC ${cbcaot_gen}/cbcaot_lib.c runtime.c ${xspe_rt}/unix/unix.c ${xspe_rt}/unix/media.c ${xspe_rt}/unix/oss.c)
# The runtime of an executable that cbcaot writes (L1): the runtime of cbcaot_rt, linked here once and static, at
# 1.75 GiB (above the images, which start at 64 KiB: elfexe.lisp refuses one that reaches it; below 2 GiB, as
# the small code model of its C wants), with the link table that cbcaot --exec fills (runtime.c,
# CBCAOT_EXEC). It is linked by the build's C compiler and the system's C library when cbcaot is built; an
# executable that cbcaot writes then needs neither (the maintainer chose (c)). GNU ld's -Ttext-segment places it
add_executable(cbcaot_exe ${cbcaot_gen}/cbcaot_rt.c runtime.c ${xspe_rt}/unix/unix.c ${xspe_rt}/unix/media.c
    ${xspe_rt}/unix/oss.c)
set_target_properties(cbcaot_exe PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${cbcaot_gen})
target_link_options(cbcaot_exe PRIVATE -static -no-pie -Wl,-Ttext-segment=0x70000000)
set(cbcaot_prefix_cbcaot_exe aot)
find_package(Threads REQUIRED)
foreach(t cbcaot cbcaot_a64 cbcaot_rt cbcaot_lib cbcaot_exe)
    string(TOUPPER ${cbcaot_prefix_${t}} env)
    target_compile_definitions(${t} PRIVATE CTIL_PREFIX=${cbcaot_prefix_${t}} "CTIL_ENV_PREFIX=\"${env}_\"")
    target_include_directories(${t} PRIVATE ${xspe_rt}/common ${xspe_rt}/unix ${XSPE_GEN_DIR})
    target_compile_options(${t} PRIVATE ${XSPE_HOST_C_FLAGS})
    target_link_libraries(${t} PRIVATE m Threads::Threads)
endforeach()
# a program run by cbcaot_rt's main never asks host_stop_requested: SIGTERM ends it at once (unix.c)
target_compile_definitions(cbcaot_rt PRIVATE CTIL_WMEM_NATIVE=1 CTIL_NO_STOP_GRACE)
target_compile_definitions(cbcaot_lib PRIVATE CTIL_WMEM_NATIVE=1 CTIL_NO_MAIN)
target_compile_definitions(cbcaot_exe PRIVATE CTIL_WMEM_NATIVE=1 CTIL_NO_STOP_GRACE CBCAOT_EXEC)
target_include_directories(cbcaot_exe PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_include_directories(cbcaot_rt PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_include_directories(cbcaot_lib PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
# the generated C: what it does not use is normal; the runtime's host functions declared for it
set_source_files_properties(${cbcaot_gen}/cbcaot.c ${cbcaot_gen}/cbcaot_a64.c PROPERTIES COMPILE_OPTIONS
    "-Wno-unused-variable;-Wno-unused-label;-Wno-unused-parameter;-Wno-unused-function;-Wno-unused-but-set-variable")
set_source_files_properties(${cbcaot_gen}/cbcaot_rt.c ${cbcaot_gen}/cbcaot_lib.c PROPERTIES COMPILE_OPTIONS
    "-Wno-unused-variable;-Wno-unused-label;-Wno-unused-parameter;-Wno-unused-function;-Wno-unused-but-set-variable;-include;${CMAKE_CURRENT_SOURCE_DIR}/runtime.h")
# cbcaot_bench (not built by default): bench/*.c by the build's C compiler at -O2, gcc at -O2 and xcc + cbcaot,
# their instructions:u and outputs side by side (bench.cmake) in xcc-bench/report.{csv,md,png}
add_custom_target(cbcaot_bench
    COMMAND ${CMAKE_COMMAND} -DCC=${CMAKE_C_COMPILER} -DXCC=$<TARGET_FILE:xcc> -DCBCAOT=$<TARGET_FILE:cbcaot>
        -DRT=$<TARGET_FILE:cbcaot_rt> -DSRC=${PROJECT_SOURCE_DIR} -DOUT=${CMAKE_BINARY_DIR}/xcc-bench
        -P ${CMAKE_CURRENT_SOURCE_DIR}/bench.cmake
    DEPENDS xcc cbcaot cbcaot_rt
    COMMENT "cbcaot: bench/*.c by cc -O2, gcc -O2 and xcc + cbcaot"
    USES_TERMINAL
    VERBATIM)
add_dependencies(cbcaot cbcaot_exe)
# cbcaot_exe_a64, the runtime of cbcaot_a64's executables: runtime.c, the unix resolute and cbcaot_rt's C (the
# same Lisp as cbcaot_exe's), compiled and linked static at 1.75 GiB by XSPE_XCC_A64_CC, an AArch64 C compiler
# with its C library (the NDK's aarch64-linux-android<API>-clang, or a cross GCC); lld places it by --image-base,
# GNU ld by -Ttext-segment. Without it cbcaot_a64 --exec takes --runtime FILE, and xcc's link for AArch64 one
# beside it (cbcaot_exe_a64)
set(XSPE_XCC_A64_CC "" CACHE STRING
    "an AArch64 C compiler that links static executables, for cbcaot_exe_a64 (tools/xcc/README.md, N6)")
if(XSPE_XCC_A64_CC)
    separate_arguments(cbcaot_a64_cc UNIX_COMMAND "${XSPE_XCC_A64_CC}")
    execute_process(COMMAND ${cbcaot_a64_cc} -Wl,--version OUTPUT_VARIABLE cbcaot_a64_ld ERROR_VARIABLE cbcaot_a64_ld
        RESULT_VARIABLE cbcaot_a64_rc)
    if(cbcaot_a64_ld MATCHES "LLD")
        set(cbcaot_a64_base -Wl,--image-base=0x70000000)
    elseif(cbcaot_a64_ld MATCHES "GNU ld")
        set(cbcaot_a64_base -Wl,-Ttext-segment=0x70000000)
    else()
        message(FATAL_ERROR "XSPE_XCC_A64_CC=${XSPE_XCC_A64_CC}: its linker is neither lld nor GNU ld "
            "(-Wl,--version gave ${cbcaot_a64_rc}: ${cbcaot_a64_ld})")
    endif()
    set(cbcaot_a64_srcs ${CMAKE_CURRENT_SOURCE_DIR}/runtime.c ${xspe_rt}/unix/unix.c ${xspe_rt}/unix/media.c
        ${xspe_rt}/unix/oss.c)
    set(cbcaot_a64_flags -DCBCAOT_EXEC -DCTIL_PREFIX=aot "-DCTIL_ENV_PREFIX=\"AOT_\"" -DCTIL_WMEM_NATIVE=1
        -DCTIL_NO_STOP_GRACE -I${xspe_rt}/common -I${xspe_rt}/unix -I${XSPE_GEN_DIR} -I${CMAKE_CURRENT_SOURCE_DIR}
        -O2 -std=c99 -ffp-contract=off)
    # cbcaot_rt.c alone takes runtime.h first (as cbcaot_exe's does), the others their own _GNU_SOURCE
    add_custom_command(OUTPUT ${cbcaot_gen}/cbcaot_exe_a64
        COMMAND ${cbcaot_a64_cc} ${cbcaot_a64_flags} -Wno-unused-variable -Wno-unused-label -Wno-unused-parameter
            -Wno-unused-function -Wno-unused-but-set-variable -include ${CMAKE_CURRENT_SOURCE_DIR}/runtime.h
            -c ${cbcaot_gen}/cbcaot_rt.c -o ${cbcaot_gen}/cbcaot_rt_a64.o
        COMMAND ${cbcaot_a64_cc} ${cbcaot_a64_flags} -static ${cbcaot_a64_base} -o ${cbcaot_gen}/cbcaot_exe_a64
            ${cbcaot_gen}/cbcaot_rt_a64.o ${cbcaot_a64_srcs} -lm
        DEPENDS ${cbcaot_gen}/cbcaot_rt.c ${cbcaot_a64_srcs} ${CMAKE_CURRENT_SOURCE_DIR}/runtime.h
        COMMENT "cbcaot: cbcaot_exe_a64, the runtime of AArch64 executables, by ${XSPE_XCC_A64_CC}"
        VERBATIM)
    add_custom_target(cbcaot_a64_runtime DEPENDS ${cbcaot_gen}/cbcaot_exe_a64)
    add_dependencies(cbcaot_a64 cbcaot_a64_runtime)
    # xcc-a64/: xcc for AArch64 hosts, as a phone runs it (N2): xcc and cbcaot_a64 built by XSPE_XCC_A64_CC (cbcaot_a64's
    # C is the one ctil wrote for this build's cbcaot_a64), the runtime and xcc's library beside them, where an xcc with
    # no XCC_LIBC_DIR and no XCC_CBCAOT_A64 takes them (README.md, "With no system C compiler")
    set(xa ${CMAKE_BINARY_DIR}/xcc-a64)
    set(xa_xcc ${PROJECT_SOURCE_DIR}/tools/xcc)
    file(GLOB xa_xcc_srcs ${xa_xcc}/*.c ${xa_xcc}/*.h)
    file(GLOB xa_libc ${xa_xcc}/libc/*.c)
    string(TOUPPER ${XSPE_PREFIX} xa_env)
    add_custom_command(OUTPUT ${xa}/xcc ${xa}/cbcaot_a64 ${xa}/cbcaot_exe_a64
        COMMAND ${CMAKE_COMMAND} -E make_directory ${xa}/libc
        COMMAND ${cbcaot_a64_cc} -O2 -std=c99 -DXCC_HOST_LINUX -I${CMAKE_BINARY_DIR}/tools/xcc/gen -static -o ${xa}/xcc
            ${xa_xcc}/main.c ${xa_xcc}/pp.c ${xa_xcc}/parse.c ${xa_xcc}/lower.c ${xa_xcc}/util.c ${xa_xcc}/cpu.c
            ${xa_xcc}/ar.c
        COMMAND ${cbcaot_a64_cc} -DCTIL_PREFIX=${XSPE_PREFIX} "-DCTIL_ENV_PREFIX=\"${xa_env}_\"" -I${xspe_rt}/common
            -I${xspe_rt}/unix -I${XSPE_GEN_DIR} -O2 -std=c99 -ffp-contract=off -Wno-unused-variable -Wno-unused-label
            -Wno-unused-parameter -Wno-unused-function -Wno-unused-but-set-variable -static -o ${xa}/cbcaot_a64
            ${cbcaot_gen}/cbcaot_a64.c ${xspe_rt}/unix/unix.c ${xspe_rt}/unix/media.c ${xspe_rt}/unix/oss.c -lm
        COMMAND ${CMAKE_COMMAND} -E copy ${cbcaot_gen}/cbcaot_exe_a64 ${xa}/cbcaot_exe_a64
        COMMAND ${CMAKE_COMMAND} -E copy ${xa_libc} ${xa_xcc}/libc/README.md ${xa}/libc/
        DEPENDS ${xa_xcc_srcs} ${xa_libc} ${cbcaot_gen}/cbcaot_a64.c ${cbcaot_gen}/cbcaot_exe_a64
        COMMENT "cbcaot: xcc-a64/, xcc for AArch64 hosts, by ${XSPE_XCC_A64_CC}"
        VERBATIM)
    add_custom_target(xcc_a64_dist DEPENDS ${xa}/xcc ${xa}/cbcaot_a64 ${xa}/cbcaot_exe_a64)
endif()
