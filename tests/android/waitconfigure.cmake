# SPDX-License-Identifier: GPL-3.0-or-later
# waitconfigure.cmake: the wait host of a kit for Android at API 35 (cmake/switch.cmake, docs/hostisa.md "Wait
# hosts"): auto leaves io_uring out and says why (Android's app seccomp filter refuses it) and resolves to epoll; an
# explicit XSPE_WAIT_HOST=io_uring builds it (the kit compiled with CTIL_WAIT_IO_URING, its run saying a refusal);
# and framewait.h's io_uring branch compiles with the NDK's headers (tests/hostisa/framewait.c, for aarch64).
# cmake -DSRC=<source> -DNDK=<an NDK r23 or later> -DOUT=<scratch> -DGEN=<generator> -DCC=<C compiler>
#       [-DCPM=<CPM_SOURCE_CACHE>] -P waitconfigure.cmake
cmake_minimum_required(VERSION 3.28)
foreach(v SRC NDK OUT GEN CC)
    if(NOT DEFINED ${v} OR "${${v}}" STREQUAL "")
        message(FATAL_ERROR "waitconfigure.cmake: -D${v}= is required")
    endif()
endforeach()
set(extra "")
if(DEFINED CPM AND NOT CPM STREQUAL "")
    list(APPEND extra -DCPM_SOURCE_CACHE=${CPM})
endif()
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
set(api 35)
set(failed "")
# XSPE_WAIT_HOST given|the host it resolves to
foreach(c "auto|epoll" "io_uring|io_uring")
    string(REPLACE "|" ";" f "${c}")
    list(GET f 0 given)
    list(GET f 1 want)
    set(b ${OUT}/${given})
    execute_process(COMMAND ${CMAKE_COMMAND} -S ${SRC} -B ${b} -G ${GEN} -DCMAKE_C_COMPILER=${CC} ${extra}
            -DXSPE_PLATFORM=android -DXSPE_ANDROID_NDK=${NDK} -DXSPE_ANDROID_API=${api} -DXSPE_MACHINE=n64
            -DXSPE_GPU=sw -DXSPE_WAIT_HOST=${given}
        RESULT_VARIABLE rc OUTPUT_VARIABLE o ERROR_VARIABLE o)
    string(REGEX REPLACE "[ \t\r\n]+" " " o1 "${o}")
    if(NOT rc EQUAL 0)
        string(APPEND failed "\n  XSPE_WAIT_HOST=${given}: exit ${rc}")
        continue()
    endif()
    file(STRINGS ${b}/CMakeCache.txt is REGEX "^XSPE_WAIT_HOST:")
    file(READ ${b}/build.ninja ninja)
    string(TOUPPER ${want} want_u)
    if(NOT ninja MATCHES "-DCTIL_WAIT_${want_u}[ \n]")
        string(APPEND failed "\n  XSPE_WAIT_HOST=${given}: the kit is not compiled with CTIL_WAIT_${want_u}")
    endif()
    if(ninja MATCHES "-DCTIL_WAIT_IO_URING[ \n]" AND NOT want STREQUAL "io_uring")
        string(APPEND failed "\n  XSPE_WAIT_HOST=${given}: the kit is compiled with CTIL_WAIT_IO_URING")
    endif()
    if(given STREQUAL "auto")
        if(NOT o1 MATCHES "XSPE_WAIT_HOST=auto resolves to epoll")
            string(APPEND failed "\n  XSPE_WAIT_HOST=auto: not resolved to epoll")
        endif()
        if(NOT o1 MATCHES "XSPE_WAIT_HOST=auto leaves io_uring out on Android: Android's app seccomp filter refuses it")
            string(APPEND failed "\n  XSPE_WAIT_HOST=auto: the reason io_uring is left out is not said")
        endif()
    endif()
endforeach()
# the io_uring branch with bionic's headers
file(GLOB clang ${NDK}/toolchains/llvm/prebuilt/*/bin/clang)
if(NOT clang)
    string(APPEND failed "\n  no clang in ${NDK}/toolchains/llvm/prebuilt")
else()
    list(GET clang 0 clang)
    execute_process(COMMAND ${clang} --target=aarch64-linux-android${api} -std=c99 -O2 -Wall -Wextra -Werror
            -DCTIL_WAIT_IO_URING "-DCTIL_HOSTISA_TABLE=\"framekit.h\"" -I${SRC}/tests/hostisa
            -I${SRC}/tools/ctil/resolute/unix -c ${SRC}/tests/hostisa/framewait.c -o ${OUT}/framewait.o
        RESULT_VARIABLE rc OUTPUT_VARIABLE o ERROR_VARIABLE o)
    if(NOT rc EQUAL 0)
        string(APPEND failed "\n  framewait.c with CTIL_WAIT_IO_URING for aarch64-linux-android${api}: exit ${rc}\n${o}")
    endif()
endif()
if(failed)
    message(FATAL_ERROR "android_wait_configure:${failed}")
endif()
message(STATUS "android_wait_configure: auto leaves io_uring out and says why, epoll at API ${api}; an explicit "
    "io_uring builds; framewait.h's io_uring branch compiles with the NDK's headers")
