# SPDX-License-Identifier: GPL-3.0-or-later
# Windows 98 (XSPE_PLATFORM=win32, cmake/win32plat.cmake; docs/run.md, "Windows 98"): the win32 resolute's forms of
# the calls Windows 98 has not (tools/ctil/resolute/win32/win9x.h), built by mingw-w64's gcc when it is here:
# - win32_w9x: tests/win32/w9xtest.c for Windows 98; its imports hold none of the calls win9x.h replaces; with
#   XSPE_TEST_WIN_WINEPREFIX (tests/window/tests.cmake) it runs under wine too (w9x.cmake)
find_program(XSPE_TEST_WIN32_CC i686-w64-mingw32-gcc)
find_program(XSPE_TEST_WIN32_OBJDUMP i686-w64-mingw32-objdump)
if(NOT XSPE_TEST_WIN32_CC OR NOT XSPE_TEST_WIN32_OBJDUMP)
    message(STATUS "win32_w9x: not registered, it needs i686-w64-mingw32-gcc and i686-w64-mingw32-objdump")
    return()
endif()
find_program(XSPE_WINE wine)
add_test(NAME win32_w9x
    COMMAND ${CMAKE_COMMAND} -DCC=${XSPE_TEST_WIN32_CC} -DOBJDUMP=${XSPE_TEST_WIN32_OBJDUMP} -DSRC=${PROJECT_SOURCE_DIR}
        -DOUT=${CMAKE_CURRENT_BINARY_DIR}/win32 -DWINE=${XSPE_WINE} -DWINEPREFIX=${XSPE_TEST_WIN_WINEPREFIX}
        -P ${CMAKE_CURRENT_LIST_DIR}/w9x.cmake)
set_tests_properties(win32_w9x PROPERTIES LABELS win32)
