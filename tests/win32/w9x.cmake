# SPDX-License-Identifier: GPL-3.0-or-later
# win32_w9x: tests/win32/w9xtest.c built as a Windows 98 program (cmake/win32plat.cmake's flags) with the win32
# resolute's win9x.h, and tests/win32/impchk.c beside it. Then:
# - its imports (OBJDUMP -p): none of the calls that Windows 98 has not and win9x.h gives in its place (NT 5 and
#   NT 6: the slim locks, the condition variables, InitOnceExecuteOnce, AddVectoredExceptionHandler,
#   GetFileSizeEx, msvcrt's _putenv_s and _stat64), and no winpthreads or UCRT DLL;
# - with WINE and WINEPREFIX, run by wine: every case ok ("w9xtest: 0 failed"). Without them it is not run here:
#   docs/run.md, "Windows 98", runs it and impchk on Windows 98 itself.
# -DCC= -DOBJDUMP= -DSRC= -DOUT= [-DWINE= -DWINEPREFIX=]
cmake_minimum_required(VERSION 3.28)
set(flags -O2 -Wall -Werror -mcrtdll=msvcrt-os -D_WIN32_WINDOWS=0x0410 -DWINVER=0x0410 -D_WIN32_WINNT=0x0400
    -DCTIL_WIN32_9X -I${SRC}/tools/ctil/resolute/win32)
file(MAKE_DIRECTORY ${OUT})
foreach(p w9xtest impchk)
    execute_process(COMMAND ${CC} ${flags} -o ${OUT}/${p}.exe ${SRC}/tests/win32/${p}.c
        RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE out)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "win32_w9x: ${p}.c does not build for Windows 98 (${CC}):\n${out}")
    endif()
endforeach()
execute_process(COMMAND ${OBJDUMP} -p ${OUT}/w9xtest.exe OUTPUT_VARIABLE dump RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "win32_w9x: ${OBJDUMP} -p w9xtest.exe failed")
endif()
set(bad)
foreach(name AcquireSRWLockExclusive ReleaseSRWLockExclusive TryAcquireSRWLockExclusive AcquireSRWLockShared
        InitializeConditionVariable SleepConditionVariableCS SleepConditionVariableSRW WakeConditionVariable
        WakeAllConditionVariable InitOnceExecuteOnce AddVectoredExceptionHandler GetFileSizeEx _putenv_s _stat64
        _wstat64 CreateFileW FindFirstFileW MoveFileExW GetFullPathNameW)
    if(dump MATCHES "[ \t]${name}\n")
        list(APPEND bad ${name})
    endif()
endforeach()
foreach(dll libwinpthread-1.dll ucrtbase.dll api-ms-win-crt)
    if(dump MATCHES "DLL Name: ${dll}")
        list(APPEND bad ${dll})
    endif()
endforeach()
if(bad)
    message(FATAL_ERROR "win32_w9x: w9xtest.exe imports what Windows 98 has not: ${bad}")
endif()
message("win32_w9x: the imports are Windows 98's")
if(WINE AND WINEPREFIX)
    execute_process(COMMAND ${CMAKE_COMMAND} -E env WINEPREFIX=${WINEPREFIX} WINEDEBUG=-all ${WINE}
            ${OUT}/w9xtest.exe Z:${OUT}
        RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err TIMEOUT 120)
    message("${out}")
    if(NOT rc EQUAL 0 OR NOT out MATCHES "w9xtest: 0 failed")
        message(FATAL_ERROR "win32_w9x: under wine: ${rc}\n${err}")
    endif()
else()
    message("win32_w9x: not run here (no XSPE_TEST_WIN_WINEPREFIX): skipped running")
endif()
