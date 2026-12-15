# SPDX-License-Identifier: GPL-3.0-or-later
# Vulkan on x11_raw with no WSI (dmabuf.c): x11_raw and vkdmabuf.c compiled, run on an Xvfb of its own with lavapipe
# (LVP) only. "skipped" with what was missing (lavapipe exports no dma-buf; Xvfb has no DRI3): compiled only then.
# cmake -DCC=... -DRT=<resolute dir> -DT=<tests/window> -DOUT=dir -DVKINC=... -DVKLIB=... -DLVP=icd.json -P dmabuf.cmake
cmake_minimum_required(VERSION 3.28)
file(MAKE_DIRECTORY ${OUT}/dmabuf)
execute_process(COMMAND ${CC} -std=c99 -O1 -Wall -Wextra -Werror -DCTIL_PREFIX=t_ "-DCTIL_WINDOW_HOST=\"x11_raw\""
        -DCTIL_WINDOW_X11 -DCTIL_WINDOW_X11_RAW -DKIT_MODEL_WINDOW_DYNAMIC=1 -I${RT}/common -I${RT}/window
        -I${RT}/vulkan -I${VKINC} -I/usr/local/include ${T}/dmabuf.c ${RT}/window/window.c ${RT}/window/winxraw.c
        ${VKLIB} -L/usr/local/lib -lxcb -o ${OUT}/dmabuf/dmabuf
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "dmabuf.c: ${err}")
endif()
if(NOT EXISTS ${LVP})
    message("skipped: no lavapipe (${LVP})")
    return()
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E env VK_DRIVER_FILES=${LVP} VK_ICD_FILENAMES=${LVP}
        sh ${T}/xvfb.sh ${OUT}/dmabuf ${OUT}/dmabuf/dmabuf
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 120)
message("${out}${err}")
if(rc EQUAL 77 OR "${out}" MATCHES "skipped")
    message("skipped (compiled only)")
elseif(NOT rc EQUAL 0)
    message(FATAL_ERROR "dma-buf on x11_raw: exit ${rc}")
endif()
