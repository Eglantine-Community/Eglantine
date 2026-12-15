# SPDX-License-Identifier: GPL-3.0-or-later
# win32_hidmsg: tests/win32/hidmsgtest.c, the winmm input back end (win32/hidmsg.c) on a win_gdi window, built as a
# Windows 98 program (cmake/win32plat.cmake's flags); with WINE and WINEPREFIX run by wine on an Xvfb of its own
# (tests/window/xvfb.sh): every case ok ("hidmsgtest: 0 failed"). Without them, compiled only: docs/hid.md, "The
# winmm back end", runs it on Windows 98 itself.
# -DCC= -DSRC= -DOUT= [-DWINE= -DWINEPREFIX=]
cmake_minimum_required(VERSION 3.28)
set(rt ${SRC}/tools/ctil/resolute)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CC} -std=c99 -O1 -Wall -Wextra -Werror -mcrtdll=msvcrt-os -D_WIN32_WINDOWS=0x0410
        -DWINVER=0x0410 -D_WIN32_WINNT=0x0400 -DCTIL_WIN32_9X -DCTIL_PREFIX=t_ -DCTIL_WIN_N=1
        "-DCTIL_WINDOW_HOST=\"win_gdi\"" -DCTIL_WINDOW_WIN -DCTIL_WINDOW_GDI -DCTIL_WINDOW_NO_VULKAN
        -DKIT_MODEL_WINDOW_DYNAMIC=1 -DCTIL_INPUT_WINMM -DCTIL_INPUT_EXTERN -I${rt}/common -I${rt}/window
        ${SRC}/tests/win32/hidmsgtest.c ${rt}/window/window.c ${rt}/window/winwin.c ${rt}/win32/hidmsg.c
        -luser32 -lgdi32 -lwinmm -o ${OUT}/hidmsgtest.exe
    RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE out)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "win32_hidmsg: hidmsgtest.c does not build for Windows 98 (${CC}):\n${out}")
endif()
if(NOT (WINE AND WINEPREFIX))
    message("compiled only (win32_hidmsg: no WINE and WINEPREFIX)")
    return()
endif()
execute_process(COMMAND sh ${SRC}/tests/window/xvfb.sh ${OUT}/hidmsg-xvfb ${CMAKE_COMMAND} -E env
        WINEPREFIX=${WINEPREFIX} WINEDEBUG=-all "WINEDLLOVERRIDES=mscoree,mshtml=" ${WINE} ${OUT}/hidmsgtest.exe
    RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err TIMEOUT 120)
message("${out}")
if(rc EQUAL 77)
    message("skipped (win32_hidmsg: no Xvfb)")
elseif(NOT rc EQUAL 0 OR NOT out MATCHES "hidmsgtest: 0 failed")
    message(FATAL_ERROR "win32_hidmsg: under wine: ${rc}\n${err}")
endif()
