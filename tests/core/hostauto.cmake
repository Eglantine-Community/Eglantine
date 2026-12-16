# SPDX-License-Identifier: GPL-3.0-or-later
# Host options (XSPE_WINDOW_HOST, XSPE_INPUT_HOST, XSPE_AUDIO_HOST, XSPE_MEDIA_HOST, XSPE_NET_HOST, XSPE_FILE_HOST,
# XSPE_WAIT_HOST) default to auto: raw/lightweight first on native builds (e.g. FreeBSD x11_raw + x11_raw_xi2 + oss +
# kevent), widest coverage on CI/dynamic builds, never ending the build when optional libraries are missing.
# cmake -DSRC=<source tree> -DOUT=<scratch dir> -P hostauto.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})

set(proj ${OUT}/proj)
file(MAKE_DIRECTORY ${proj})
file(WRITE ${proj}/CMakeLists.txt "cmake_minimum_required(VERSION 3.28)
project(hostauto NONE)
if(DEFINED TEST_SYS)
    set(CMAKE_SYSTEM_NAME \"\${TEST_SYS}\")
endif()
if(TEST_SYS STREQUAL \"Windows\")
    set(WIN32 TRUE)
    set(APPLE FALSE)
elseif(TEST_SYS STREQUAL \"Darwin\")
    set(WIN32 FALSE)
    set(APPLE TRUE)
else()
    set(WIN32 FALSE)
    set(APPLE FALSE)
endif()
set(XSPE_MACHINE test)
set(XSPE_HOST \"\${TEST_CPU}\")
set(XSPE_GPU \"\${TEST_GPU}\")
set(XSPE_MACHINE_MODES hle)
set(XSPE_BUILD_MODEL \"\${TEST_MODEL}\")
set(XSPE_WINDOW_MODEL \"\${TEST_WIN_MODEL}\")
set(XSPE_CPU_MODEL \"\${TEST_MODEL}\")
include(\"\${XSPE_SRC}/cmake/switch.cmake\")
message(STATUS \"HOSTS: win=\${XSPE_WINDOW_HOST_IS} in=\${XSPE_INPUT_HOST_IS} aud=\${XSPE_AUDIO_HOST_IS} med=\${XSPE_MEDIA_HOST_IS} net=\${XSPE_NET_HOST_IS} file=\${XSPE_FILE_HOST_IS} wait=\${XSPE_WAIT_HOST_IS}\")
message(STATUS \"CACHE: win=\${XSPE_WINDOW_HOST} in=\${XSPE_INPUT_HOST} aud=\${XSPE_AUDIO_HOST} med=\${XSPE_MEDIA_HOST} net=\${XSPE_NET_HOST} file=\${XSPE_FILE_HOST} wait=\${XSPE_WAIT_HOST}\")
")

set(fake_sdl_inc ${OUT}/sdl/include)
set(fake_sdl_lib ${OUT}/sdl/libSDL3.a)
file(MAKE_DIRECTORY ${fake_sdl_inc}/SDL3)
file(WRITE ${fake_sdl_inc}/SDL3/SDL.h "")
file(WRITE ${fake_sdl_lib} "")

set(failed "")
macro(check_hosts name args want)
    set(dir ${OUT}/${name})
    file(REMOVE_RECURSE ${dir})
    file(MAKE_DIRECTORY ${dir})
    execute_process(COMMAND ${CMAKE_COMMAND} -E env --unset=DISPLAY --unset=WAYLAND_DISPLAY
            ${CMAKE_COMMAND} -S ${proj} -B ${dir} -DXSPE_SRC=${SRC} ${args}
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
    set(all "${out}${err}")
    if(NOT rc EQUAL 0)
        string(APPEND failed "\n  ${name}: configure failed (${rc}): ${all}")
    elseif(NOT all MATCHES "${want}")
        string(APPEND failed "\n  ${name}: missing \"${want}\" in:\n${all}")
    elseif(NOT all MATCHES "CACHE: win=auto in=auto aud=auto med=auto net=auto file=auto wait=auto")
        string(APPEND failed "\n  ${name}: defaults are not all auto:\n${all}")
    endif()
    message(STATUS "${name}: ok")
endmacro()

set(no_sdl "-DXSPE_SDL3_INCLUDE=XSPE_SDL3_INCLUDE-NOTFOUND;-DXSPE_SDL3_LIBRARY=XSPE_SDL3_LIBRARY-NOTFOUND")
set(yes_sdl "-DXSPE_SDL3_INCLUDE=${fake_sdl_inc};-DXSPE_SDL3_LIBRARY=${fake_sdl_lib}")

# FreeBSD native (raw GPU: x11_raw + x11_raw_xi2 + oss + kevent, even when SDL3 is installed)
check_hosts(fbsd-native
    "-DTEST_SYS=FreeBSD;-DTEST_CPU=x86;-DTEST_GPU=amdgpu;-DTEST_MODEL=native;-DTEST_WIN_MODEL=native;${yes_sdl}"
    "HOSTS: win=x11_raw in=x11_raw_xi2 aud=oss med=ffmpeg net=sockets file=mmap wait=kevent")

# FreeBSD native with Vulkan: prefers WSI-capable X11 host (x11_xcb/x11_xlib/sdl3) over no-WSI x11_raw
check_hosts(fbsd-native-vk
    "-DTEST_SYS=FreeBSD;-DTEST_CPU=x86;-DTEST_GPU=vk;-DTEST_MODEL=native;-DTEST_WIN_MODEL=native;${yes_sdl}"
    "HOSTS: win=(x11_xcb|x11_xlib|sdl3) in=(x11_xinput|x11_core|sdl3) aud=oss med=ffmpeg net=sockets file=mmap wait=kevent")

# FreeBSD CI (dynamic): sdl3 window+input when SDL3 exists, oss audio (universal on FreeBSD)
check_hosts(fbsd-ci-sdl
    "-DTEST_SYS=FreeBSD;-DTEST_CPU=x86;-DTEST_GPU=vk;-DTEST_MODEL=dynamic;-DTEST_WIN_MODEL=dynamic;${yes_sdl}"
    "HOSTS: win=sdl3 in=sdl3 aud=oss med=ffmpeg net=sockets file=mmap wait=kevent")

# Linux native (raw/lightweight first, even when SDL3 is installed)
check_hosts(linux-native
    "-DTEST_SYS=Linux;-DTEST_CPU=x86;-DTEST_GPU=amdgpu;-DTEST_MODEL=native;-DTEST_WIN_MODEL=native;${yes_sdl}"
    "HOSTS: win=x11_raw in=x11_raw_xi2 aud=(pipewire|alsa|tinyalsa) med=ffmpeg net=(io_uring_raw|sockets) file=(io_uring_raw|mmap) wait=(io_uring|epoll)")

# Linux native with Vulkan: prefers WSI-capable X11 host (x11_xcb/x11_xlib/sdl3) so present.c has a surface
check_hosts(linux-native-vk
    "-DTEST_SYS=Linux;-DTEST_CPU=x86;-DTEST_GPU=vk;-DTEST_MODEL=native;-DTEST_WIN_MODEL=native;${yes_sdl}"
    "HOSTS: win=(x11_xcb|x11_xlib|sdl3) in=(x11_xinput|x11_core|sdl3) aud=(pipewire|alsa|tinyalsa) med=ffmpeg net=(io_uring_raw|sockets) file=(io_uring_raw|mmap) wait=(io_uring|epoll)")

# Linux CI (dynamic) with SDL3: widest coverage (sdl3 window/input/audio, sockets, mmap, poll)
check_hosts(linux-ci-sdl
    "-DTEST_SYS=Linux;-DTEST_CPU=x86;-DTEST_GPU=vk;-DTEST_MODEL=dynamic;-DTEST_WIN_MODEL=dynamic;${yes_sdl}"
    "HOSTS: win=sdl3 in=sdl3 aud=sdl3 med=ffmpeg net=sockets file=mmap wait=poll")

# Linux CI (dynamic) without SDL3: falls back cleanly to WSI-capable X11 (or x11_raw if no XCB/Xlib) and never fails
check_hosts(linux-ci-nosdl
    "-DTEST_SYS=Linux;-DTEST_CPU=x86;-DTEST_GPU=vk;-DTEST_MODEL=dynamic;-DTEST_WIN_MODEL=dynamic;${no_sdl}"
    "HOSTS: win=(x11_xcb|x11_xlib|x11_raw) in=(x11_xinput|x11_core|x11_raw) aud=(pipewire|pulse|alsa|tinyalsa|none) med=ffmpeg net=sockets file=mmap wait=poll")

# Windows native (dx12): raw Win32 window + rawinput + iocp + wsapoll + native wait
check_hosts(win-native-dx12
    "-DTEST_SYS=Windows;-DTEST_CPU=x86;-DTEST_GPU=dx12;-DTEST_MODEL=native;-DTEST_WIN_MODEL=native;${no_sdl}"
    "HOSTS: win=win_raw in=rawinput_xinput_dll aud=asio med=ffmpeg net=wsapoll file=iocp wait=native")

# Windows CI (vk, with SDL3): widest coverage
check_hosts(win-ci-vk-sdl
    "-DTEST_SYS=Windows;-DTEST_CPU=x86;-DTEST_GPU=vk;-DTEST_MODEL=dynamic;-DTEST_WIN_MODEL=dynamic;${yes_sdl}"
    "HOSTS: win=sdl3 in=sdl3 aud=sdl3 med=ffmpeg net=wsapoll file=iocp wait=native")

# macOS native (mtl with SDL3)
check_hosts(mac-native-mtl
    "-DTEST_SYS=Darwin;-DTEST_CPU=a64;-DTEST_GPU=mtl;-DTEST_MODEL=native;-DTEST_WIN_MODEL=native;${yes_sdl}"
    "HOSTS: win=sdl3 in=sdl3 aud=sdl3 med=ffmpeg net=sockets file=mmap wait=kevent")

# macOS without SDL3: falls back cleanly to none (never ends the build)
check_hosts(mac-native-nosdl
    "-DTEST_SYS=Darwin;-DTEST_CPU=a64;-DTEST_GPU=sw;-DTEST_MODEL=native;-DTEST_WIN_MODEL=native;${no_sdl}"
    "HOSTS: win=none in=none aud=none med=ffmpeg net=sockets file=mmap wait=kevent")

# MS-DOS: direct display, dos input, pcm audio, no media/net, int21 file, native wait
check_hosts(dos-native
    "-DTEST_SYS=Linux;-DTEST_CPU=i386;-DTEST_GPU=sw;-DTEST_MODEL=native;-DTEST_WIN_MODEL=native;-DXSPE_PLATFORM=dos;${no_sdl}"
    "HOSTS: win=none in=dos aud=pcm med=none net=none file=int21 wait=native")

if(failed)
    message(FATAL_ERROR "hostauto:${failed}")
endif()
message(STATUS "cmake_host_auto: all 12 platform/model cases passed")
