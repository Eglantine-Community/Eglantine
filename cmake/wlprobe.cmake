# SPDX-License-Identifier: GPL-3.0-or-later
# The Wayland compositor and the kernel's dma-buf devices probed at configure (cmake/switch.cmake: the window host
# wayland_raw with the window build model native, XSPE_WINDOW_MODEL=native): tools/wlprobe compiled and run against
# XSPE_WAYLAND_DISPLAY (else WAYLAND_DISPLAY). Its facts, a Lisp list of keywords, become XSPE_WINDOW_FACTS, from
# which the solver chooses wayland_raw's ways (src/hostisa/window/wayland_raw.lisp's :choices, cmake/hostisa.cmake):
# the kit then has only the ways it chose. Probed again when the display, the probe or wlraw.c changes. The probe
# makes no surface: it binds globals, reads the dma-buf feedback, and disconnects. With no compositor named (a
# headless machine, CI) the facts are :dynamic: the run chooses at its connect, and the configure says so. A
# compositor named that cannot be reached is an error that says the way out, never a quiet build of the floor.
# Sets XSPE_WINDOW_FACTS.
macro(xspe_wl_probe)
    set(xspe_wp_dir ${CMAKE_BINARY_DIR}/gen)
    set(xspe_wp_src ${PROJECT_SOURCE_DIR}/tools/wlprobe/wlprobe.c)
    set(xspe_wp_display "${XSPE_WAYLAND_DISPLAY}")
    if(NOT xspe_wp_display)
        set(xspe_wp_display "$ENV{WAYLAND_DISPLAY}")
    endif()
    if(NOT xspe_wp_display)
        message(NOTICE "XSPE_WINDOW_MODEL=native and no Wayland compositor to probe (XSPE_WAYLAND_DISPLAY and "
            "WAYLAND_DISPLAY are empty): wayland_raw's ways are chosen at run time; -DXSPE_WAYLAND_DISPLAY=NAME bakes "
            "the compositor the kit will run on")
        set(XSPE_WINDOW_FACTS ":dynamic")
    else()
        file(SHA256 ${xspe_wp_src} xspe_wp_h1)
        file(SHA256 ${PROJECT_SOURCE_DIR}/tools/ctil/resolute/window/wlraw.c xspe_wp_h2)
        set(xspe_wp_key "${xspe_wp_display} ${xspe_wp_h1} ${xspe_wp_h2} ${XSPE_MACHINE_DISPLAY_FOURCC}")
        if(NOT DEFINED XSPE_WL_FACTS_PROBED OR NOT "${XSPE_WL_PROBE_KEY}" STREQUAL "${xspe_wp_key}")
            file(MAKE_DIRECTORY ${xspe_wp_dir})
            execute_process(COMMAND ${CMAKE_C_COMPILER} -std=c99 -O1
                -I${PROJECT_SOURCE_DIR}/tools/ctil/resolute/window ${xspe_wp_src} -o ${xspe_wp_dir}/wlprobe
                ERROR_VARIABLE xspe_wp_err RESULT_VARIABLE xspe_wp_rc)
            if(NOT xspe_wp_rc EQUAL 0)
                if(XSPE_WINDOW_HOST STREQUAL "auto" AND NOT XSPE_WAYLAND_DISPLAY)
                    message(STATUS "Wayland probe: tools/wlprobe did not build under XSPE_WINDOW_HOST=auto; using dynamic Wayland ways")
                    set(XSPE_WINDOW_FACTS ":dynamic")
                    set(xspe_wp_ok OFF)
                else()
                    message(FATAL_ERROR "tools/wlprobe does not build: ${xspe_wp_err}")
                endif()
            else()
                set(xspe_wp_ok ON)
            endif()
            if(xspe_wp_ok)
                execute_process(COMMAND ${CMAKE_COMMAND} -E env --unset=WAYLAND_SOCKET ${xspe_wp_dir}/wlprobe
                        ${xspe_wp_display} ${XSPE_MACHINE_DISPLAY_FOURCC}
                    OUTPUT_VARIABLE xspe_wp_out ERROR_VARIABLE xspe_wp_err RESULT_VARIABLE xspe_wp_rc TIMEOUT 30
                    OUTPUT_STRIP_TRAILING_WHITESPACE)
                if(NOT xspe_wp_rc EQUAL 0 OR NOT xspe_wp_out MATCHES "^\\(.*\\)$")
                    if(XSPE_WINDOW_HOST STREQUAL "auto" AND NOT XSPE_WAYLAND_DISPLAY)
                        string(STRIP "${xspe_wp_err}" xspe_wp_err)
                        message(STATUS "Wayland probe: ${xspe_wp_display} unreachable under XSPE_WINDOW_HOST=auto (${xspe_wp_err}); using dynamic Wayland ways")
                        set(XSPE_WINDOW_FACTS ":dynamic")
                        set(xspe_wp_ok OFF)
                    else()
                        message(FATAL_ERROR "XSPE_WINDOW_MODEL=native: the Wayland compositor ${xspe_wp_display} cannot be "
                            "probed (${xspe_wp_err}): -DXSPE_WAYLAND_DISPLAY=NAME for the compositor the kit will run on, or "
                            "-DXSPE_WINDOW_MODEL=dynamic (the ways chosen at run time)")
                    endif()
                endif()
            endif()
            if(xspe_wp_ok)
                set(XSPE_WL_FACTS_PROBED "${xspe_wp_out}" CACHE INTERNAL "the Wayland compositor's facts (tools/wlprobe)")
                set(XSPE_WL_PROBE_KEY "${xspe_wp_key}" CACHE INTERNAL "what the Wayland facts were probed from")
                string(REGEX MATCHALL "wlprobe: [^\n]*" xspe_wp_lines "${xspe_wp_err}")
                foreach(l ${xspe_wp_lines})
                    message(STATUS "${l}")
                endforeach()
            endif()
        else()
            set(xspe_wp_ok ON)
        endif()
        if(xspe_wp_ok)
            set(XSPE_WINDOW_FACTS "${XSPE_WL_FACTS_PROBED}")
            message(STATUS "wayland_raw's facts baked (from ${xspe_wp_display}): ${XSPE_WINDOW_FACTS}")
        endif()
    endif()
endmacro()
