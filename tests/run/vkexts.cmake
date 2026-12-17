# SPDX-License-Identifier: GPL-3.0-or-later
# The presenter built against Vulkan headers that lack an extension the device has (cmake/vkexts.cmake): the
# header cmake/vkexts.cmake writes for such headers (XSPE_VK_HAS_<EXT> 0, the name in XSPE_VK_HEADERS_LACK), here
# for EXT, put ahead of the build's <build>/gen/vkexts.h. The presenter's paths for EXT are compiled out (the
# build passes -Werror), the run opens the device as one without EXT, and says once on stderr that the device has
# EXT and the headers lack it. The same kit with the build's own vkexts.h says nothing of EXT. The device is the
# build's (vklimits.h): when vulkaninfo gave it and it lacks EXT, the warning is not wanted. The machine is the
# watchdog test's (tests/run/watchdog.lisp), run headless for a few instructions.
# cmake -DCTIL=... -DCC=... -DRT=<resolute dir> -DGEN=<build>/gen -DVKINC=... -DVKLIB=... -DINPUT="files"
#       -DEXT=VK_KHR_dynamic_rendering_local_read -DOUT=dir -P vkexts.cmake
cmake_minimum_required(VERSION 3.28)
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../prefix.cmake)
file(MAKE_DIRECTORY ${OUT}/lackhdr)

# VK_KHR_dynamic_rendering_local_read -> XSPE_VK_HAS_KHR_DYNAMIC_RENDERING_LOCAL_READ, KHR_DYNAMIC_RENDERING_LOCAL_READ
string(REGEX REPLACE "^VK_" "" up "${EXT}")
string(TOUPPER "${up}" up)
file(READ ${GEN}/vkexts.h h)
if(NOT h MATCHES "#define XSPE_VK_HAS_${up} 1")
    message(FATAL_ERROR "${GEN}/vkexts.h has no XSPE_VK_HAS_${up} 1: the build's headers lack ${EXT} already, or the "
        "presenter no longer tests it (pick another EXT):\n${h}")
endif()
string(REPLACE "#define XSPE_VK_HAS_${up} 1" "#define XSPE_VK_HAS_${up} 0" h "${h}")
string(REPLACE "#define XSPE_VK_HEADERS_LACK" "#define XSPE_VK_HEADERS_LACK \"${EXT}\"," h "${h}")
file(WRITE ${OUT}/lackhdr/vkexts.h "${h}")

execute_process(COMMAND ${CTIL} --emit ${OUT}/vkexts.c ${ctil_cache_args} -R ${host_res},vulkan ${ctil_prefix} ${INPUT}
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
set(flags -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label -Wno-unused-parameter
    -Wno-unused-function -Wno-unused-but-set-variable ${cc_prefix})
# the lacking header ahead of the build's (CC carries -I<build>/gen)
set(cc_lack ${CC})
list(FIND cc_lack "-I${GEN}" at)
if(at EQUAL -1)
    message(FATAL_ERROR "CC (${CC}) has no -I${GEN}")
endif()
list(INSERT cc_lack ${at} "-I${OUT}/lackhdr")
foreach(how build lack)
    if(how STREQUAL "lack")
        set(CC ${cc_lack})
    endif()
    xspe_cc_build(${OUT}/${how}${host_exe}
        FLAGS ${flags} ${host_inc} -I${RT}/vulkan -I${VKINC}
        SOURCES ${OUT}/vkexts.c ${host_src} ${RT}/vulkan/vulkan.c ${RT}/vulkan/present.c
        LINK ${VKLIB} ${host_libs})
endforeach()

# the build's device has EXT (vulkaninfo, a device build), else only the run can say
set(dev_has "")
if(EXISTS ${GEN}/vklimits.h)
    file(READ ${GEN}/vklimits.h lim)
    if(lim MATCHES "#define KIT_VK_EXTENSION_${up} 1")
        set(dev_has 1)
    elseif(lim MATCHES "#define KIT_VK_EXTENSION_")
        set(dev_has 0)
    endif()
endif()
set(warn "present: warning: the device has [^\n]*${EXT}[^\n]*, which this build's Vulkan headers [(]VK_HEADER_VERSION [0-9]+[)] lack: the headers are older than the device, and the build goes without them; newer Vulkan headers let it use them\n")
set(failed "")
foreach(how build lack)
    execute_process(COMMAND ${OUT}/${how}${host_exe} --headless --insns 1000 image WORKING_DIRECTORY ${OUT}
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 120)
    message("${how} (exit ${rc}):\n${out}${err}")
    if(NOT err MATCHES "present: Vulkan device ")
        if(err MATCHES "no Vulkan|SKIP")
            message("SKIP: no Vulkan device")
            return()
        endif()
        string(APPEND failed "\n  ${how}: the device was not opened (exit ${rc})")
        continue()
    endif()
    if(NOT rc EQUAL 0)
        string(APPEND failed "\n  ${how}: exit ${rc}")
    endif()
    # the warnings, counted by their start (a line has a ";", which a CMake list would split at)
    string(REGEX MATCHALL "present: warning: the device has " said "${err}")
    list(LENGTH said n)
    if(how STREQUAL "build")
        if(err MATCHES "the device has [^\n]*${EXT}")
            string(APPEND failed "\n  build: ${EXT} said compiled out, and the build's headers have it")
        endif()
    elseif(dev_has STREQUAL "0")
        if(err MATCHES "the device has [^\n]*${EXT}")
            string(APPEND failed "\n  lack: ${EXT} said, and the build's device (vulkaninfo) has it not")
        endif()
    elseif(NOT err MATCHES "${warn}")
        if(dev_has STREQUAL "1")
            string(APPEND failed "\n  lack: the device has ${EXT} (vulkaninfo), and no warning names it")
        else()
            message("lack: no warning: the run's device may have no ${EXT} (a spec build cannot say)")
        endif()
    elseif(NOT n EQUAL 1)
        string(APPEND failed "\n  lack: ${n} warnings, 1 wanted")
    endif()
endforeach()
if(failed)
    message(FATAL_ERROR "the presenter against headers without ${EXT}:${failed}")
endif()
message("the presenter against headers without ${EXT}: built (-Werror), ran, and said so")
