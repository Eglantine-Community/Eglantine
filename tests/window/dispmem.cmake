# SPDX-License-Identifier: GPL-3.0-or-later
# Display memory shown in place (tests/window/dispmem.lisp): the program lowered with ctil and compiled with the unix
# resolute, the screen resolute and the wayland_raw window (the `guest' choice the run's: tests/window/dispkit.h),
# run as the child of the test's own Wayland server (tests/window/wayland.c, WL_TEST_MODE 4), never the session's
# compositor. The server checks each pixel of the display buffers it samples, and that a buffer shown again shows
# the guest's new pixels through its first import. Skipped with no /dev/udmabuf.
# cmake -DCTIL=... -DCC=... -DPREFIX=... -DRT=<resolute dir> -DT=<tests/window> -DOUT=dir -DINPUT="lisp;..." -P dispmem.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${T}/../prefix.cmake)
set(dir ${OUT}/dispmem)
file(MAKE_DIRECTORY ${dir})
execute_process(COMMAND ${CTIL} --emit ${dir}/dispmem.c -R unix,screen ${ctil_prefix} ${INPUT} ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
execute_process(COMMAND ${CC} -std=c99 -O1 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label
        -Wno-unused-parameter -Wno-unused-function -Wno-unused-but-set-variable ${cc_prefix} -DCTIL_WINDOW_WAYLAND
        -DCTIL_WINDOW_NO_VULKAN "-DCTIL_HOSTISA_TABLE=\"dispkit.h\"" -I${T} ${host_inc} -I${RT}/window -I${RT}/screen
        ${dir}/dispmem.c ${host_src} ${RT}/screen/screen.c ${RT}/window/winwlraw.c ${host_libs} -o ${dir}/dispmem
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the program does not build: ${err}${out}")
endif()
execute_process(COMMAND ${CC} -std=c99 -O1 -Wall -Wextra -Werror -DCTIL_PREFIX=t_ -DCTIL_WINDOW_WAYLAND -DWL_TEST_MODE=4
        -DCTIL_WINDOW_NO_VULKAN -I${RT}/common -I${RT}/window ${T}/wayland.c ${RT}/window/window.c
        ${RT}/window/winwlraw.c -o ${dir}/server
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the server does not build: ${err}")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E env --unset=WAYLAND_DISPLAY --unset=WAYLAND_SOCKET
        ${dir}/server ${dir}/dispmem
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
message("${out}${err}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "display memory in place: exit ${rc}")
endif()
# the screen's count: three shows in place, the held one refused and counted (said once)
if(NOT err MATCHES "display buffers shown in place 3 \\(no copy\\), copied 1 \\(the window held them\\) and 0")
    message(FATAL_ERROR "the screen's counts are not 3 in place, 1 held, 0 not imported")
endif()
