# SPDX-License-Identifier: GPL-3.0-or-later
# win32plat.cmake: the emulator binary for Windows by a mingw-w64 cross compiler (XSPE_PLATFORM=win32; docs/run.md,
# "Windows 98"), included by cmake/switch.cmake. As cmake/android.cmake does for Android, the build stays the
# building system's own: ctil and the generator tools are its programs, and only the kit target is compiled and
# linked by mingw-w64's gcc, through the target's C compiler and linker launchers (xspe_win32_kit below). The kit is
# the win32 resolute (tools/ctil/resolute/win32) with the hosts whose rows name win32 (cmake/hostrow.cmake).
#
# The choices, all at build time:
#   XSPE_WIN32_OS  the oldest Windows the kit runs on: win98se (Windows 98 Second Edition, 4.10.2222). Its version
#                  (major * 100 + minor, XSPE_WIN32_LEVEL) is the level of the host rows' win32>=<version> tokens,
#                  and the headers are told it (_WIN32_WINDOWS, WINVER, _WIN32_WINNT), so that a call of a later
#                  Windows is a compile error, not a binary that Windows 98 refuses to load
#   XSPE_WIN32_CC  the mingw-w64 C compiler (default i686-w64-mingw32-gcc). The kit links msvcrt.dll (-mcrtdll=
#                  msvcrt-os), the C library of every Windows from 98 SE on, never the UCRT; libgcc is static
# The CPU is the IA-32 model's (XSPE_HOST=i386, XSPE_I386_MODELS, XSPE_I386_HOST_MARCH: cmake/i386host.cmake).
set(XSPE_WIN32_OS win98se CACHE STRING "the oldest Windows the kit runs on: win98se")
set_property(CACHE XSPE_WIN32_OS PROPERTY STRINGS win98se)
set(XSPE_WIN32_CC i686-w64-mingw32-gcc CACHE STRING "the mingw-w64 C compiler of the kit (XSPE_PLATFORM=win32)")

# the versions, major * 100 + minor, and their names
set(xspe_win32_level_win98se 410)
set(xspe_win32_name_win98se "Windows 98 SE")
if(NOT DEFINED xspe_win32_level_${XSPE_WIN32_OS})
    message(FATAL_ERROR "XSPE_WIN32_OS=${XSPE_WIN32_OS}: win98se (the one Windows this build is described for)")
endif()
set(XSPE_WIN32_LEVEL ${xspe_win32_level_${XSPE_WIN32_OS}})
if(NOT XSPE_HOST STREQUAL "i386")
    message(FATAL_ERROR "XSPE_PLATFORM=win32 with XSPE_WIN32_OS=${XSPE_WIN32_OS} needs XSPE_HOST=i386 "
        "(${xspe_win32_name_${XSPE_WIN32_OS}} is 32-bit), not ${XSPE_HOST}")
endif()
find_program(XSPE_WIN32_CC_PATH NAMES ${XSPE_WIN32_CC})
if(NOT XSPE_WIN32_CC_PATH)
    message(FATAL_ERROR "XSPE_PLATFORM=win32: XSPE_WIN32_CC=${XSPE_WIN32_CC} is not found (a mingw-w64 gcc, such as "
        "i686-w64-mingw32-gcc)")
endif()

# the version as the headers take it: 9x's _WIN32_WINDOWS and WINVER, and an NT version below every NT 5 call
math(EXPR xspe_win32_hex "((${XSPE_WIN32_LEVEL} / 100) << 8) | (${XSPE_WIN32_LEVEL} % 100)" OUTPUT_FORMAT HEXADECIMAL)
set(xspe_win32_flags -mcrtdll=msvcrt-os -D_WIN32_WINDOWS=${xspe_win32_hex} -DWINVER=${xspe_win32_hex})
if(XSPE_WIN32_LEVEL LESS 500)
    list(APPEND xspe_win32_flags -D_WIN32_WINNT=0x0400 -DCTIL_WIN32_9X)
endif()
list(APPEND xspe_win32_flags -DCTIL_WIN32_LEVEL=${XSPE_WIN32_LEVEL})
get_property(xspe_win32_said GLOBAL PROPERTY XSPE_WIN32_SAID)
if(NOT xspe_win32_said)
    set_property(GLOBAL PROPERTY XSPE_WIN32_SAID TRUE)
    message(STATUS "Windows: ${xspe_win32_name_${XSPE_WIN32_OS}} (${XSPE_WIN32_LEVEL}), ${XSPE_WIN32_CC_PATH}, msvcrt.dll")
endif()

# The launchers: the build's C compiler (the first argument CMake gives) left out, mingw-w64's gcc with the version's
# flags in its place. The building system's libraries (-lpthread, -lrt, -ldl: Threads::Threads and the others) are
# dropped: Windows has its threads and clocks in kernel32, and winpthreads is not linked
set(XSPE_WIN32_LAUNCHER ${CMAKE_BINARY_DIR}/win32-cc.sh)
string(REPLACE ";" " " xspe_win32_flags_sh "${xspe_win32_flags}")
file(WRITE ${XSPE_WIN32_LAUNCHER}.new "#!/bin/sh
# made by cmake/win32plat.cmake: mingw-w64's gcc in place of the build's C compiler (\$1)
shift
n=\$#
i=0
while [ \$i -lt \$n ]; do
    a=\$1
    shift
    case \"\$a\" in -lpthread|-lrt|-ldl|-pthread) ;; *) set -- \"\$@\" \"\$a\" ;; esac
    i=\$((i + 1))
done
exec '${XSPE_WIN32_CC_PATH}' ${xspe_win32_flags_sh} \"\$@\"
")
file(CHMOD ${XSPE_WIN32_LAUNCHER}.new PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE
    WORLD_READ WORLD_EXECUTE)
file(RENAME ${XSPE_WIN32_LAUNCHER}.new ${XSPE_WIN32_LAUNCHER})

# xspe_win32_kit(<target>): <target> compiled and linked for Windows: the launchers, the building CPU's flags
# (XSPE_NATIVE_CFLAGS, add_compile_options) taken off, a console program of subsystem 4.0 with libgcc in it, named
# <name>.exe
function(xspe_win32_kit target)
    set_target_properties(${target} PROPERTIES C_COMPILER_LAUNCHER ${XSPE_WIN32_LAUNCHER}
        C_LINKER_LAUNCHER ${XSPE_WIN32_LAUNCHER} SUFFIX .exe)
    get_target_property(opts ${target} COMPILE_OPTIONS)
    if(opts)
        list(REMOVE_ITEM opts ${XSPE_NATIVE_CFLAGS})
        set_target_properties(${target} PROPERTIES COMPILE_OPTIONS "${opts}")
    endif()
    target_link_options(${target} PRIVATE -static-libgcc -Wl,--subsystem,console:4.0 -Wl,--major-os-version,4
        -Wl,--minor-os-version,0)
    target_link_libraries(${target} PRIVATE kernel32 user32 gdi32 winmm)
endfunction()
