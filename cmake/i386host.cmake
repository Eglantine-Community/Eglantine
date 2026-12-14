# SPDX-License-Identifier: GPL-3.0-or-later
# i386host.cmake: the C of a build whose CPU host is IA-32 (XSPE_HOST=i386, src/isa/x86/ia32), included by
# cmake/kit.cmake. The binary is 32-bit (-m32), for the host's -march (XSPE_I386_HOST_MARCH when set,
# i486 on DOS when IA-32 is also a guest so a q35/xbox guest model does not set the DOS host's -march,
# else XSPE_I386_MARCH from XSPE_I386_MODELS in src/isa/x86/files.cmake), and its guest memory is one
# of the layouts of the unix resolute (tools/ctil/resolute/unix/unix.h):
#
#   XSPE_HOST_MEM=window   (the default) XSPE_HOST_MEM_WINDOW bytes, 1 GiB by default, reserved where
#                          the system puts them; an offset past them stops the program. It needs nothing
#                          of the host's own layout, so it works on every system and for every machine
#                          whose offsets (after the host map, XSPE_HOST_MAP) stay under the window.
#   XSPE_HOST_MEM=regions  the 256 MiB regions of XSPE_HOST_MEM_REGIONS (a mask, bit r for offsets
#                          r << 28 ..) mapped at their own address, each with MAP_FIXED; refused at start
#                          when the host has something there. All 4 GiB of offsets but the host's own:
#                          for a machine whose layout (and an XOR host map) keeps away from them.
#                          On win32 XSPE_HOST_MEM_PLACE may put regions at other host regions instead.
# (XSPE_HOST_MEM and its sizes are declared in cmake/switch.cmake, which gives the build model :mem-size)
set(XSPE_I386_HOST_MARCH "" CACHE STRING
    "C compiler -march for an IA-32 CPU host (empty: i486 on DOS when i386 is also a guest, else XSPE_I386_MARCH from XSPE_I386_MODELS)")
if(XSPE_I386_HOST_MARCH)
    set(XSPE_I386_HOST_MARCH_IS ${XSPE_I386_HOST_MARCH})
elseif(XSPE_PLATFORM STREQUAL "dos" AND "x86" IN_LIST XSPE_GUESTS AND (XSPE_I386_BUS OR XSPE_I386_SYSTEM))
    set(XSPE_I386_HOST_MARCH_IS i486)
else()
    set(XSPE_I386_HOST_MARCH_IS ${XSPE_I386_MARCH})
endif()
if(NOT XSPE_PLATFORM STREQUAL "android")
    set(XSPE_HOST_C_FLAGS -m32 -march=${XSPE_I386_HOST_MARCH_IS})
    set(XSPE_HOST_LINK_FLAGS -m32)
endif()
if(XSPE_HOST_MEM STREQUAL "window")
    list(APPEND XSPE_HOST_C_FLAGS -DCTIL_MEM_WINDOW=${XSPE_HOST_MEM_WINDOW}u)
elseif(XSPE_HOST_MEM STREQUAL "regions")
    list(APPEND XSPE_HOST_C_FLAGS -DCTIL_MEM_REGIONS=${XSPE_HOST_MEM_REGIONS})
    # the places of the regions not at their own address (XSPE_HOST_MEM_PLACE, cmake/switch.cmake)
    if(xspe_mem_place_c)
        list(APPEND XSPE_HOST_C_FLAGS -DCTIL_MEM_PLACED)   # CTIL_MEM_PLACE in <build>/gen/memplace.h
    endif()
endif()
# no 32-bit Vulkan loader, SDL 3 or FFmpeg here: the binary runs with --no-gpu (resolute/nogpu); its media
# host is none (cmake/switch.cmake)
set(XSPE_WITH_VULKAN OFF CACHE BOOL "the binary has the Vulkan presenter (OFF: resolute/nogpu, --no-gpu only)" FORCE)
set(XSPE_WITH_SDL3 OFF CACHE BOOL "" FORCE)
