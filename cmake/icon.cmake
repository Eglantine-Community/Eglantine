# SPDX-License-Identifier: GPL-3.0-or-later
# The window's icon: <SVG> drawn at <SIZE> x <SIZE> pixels by rsvg-convert (librsvg), its PNG bytes written as <OUT>
# (xspe_icon.h: static const unsigned char xspe_icon_png[] = {...};), which the sdl3 resolute decodes with
# SDL_LoadPNG_IO and gives to SDL_SetWindowIcon (tools/ctil/resolute/sdl3/sdl3.c). Run when the binary is built,
# since the picture is made from dist/mascot.svg and never kept in the tree.
# cmake -DRSVG=<rsvg-convert> -DSVG=<file.svg> -DSIZE=<pixels> -DOUT=<file.h> -P icon.cmake
cmake_minimum_required(VERSION 3.28)
foreach(arg RSVG SVG SIZE OUT)
    if(NOT DEFINED ${arg} OR "${${arg}}" STREQUAL "")
        message(FATAL_ERROR "icon.cmake: ${arg} is not given: run it as cmake -DRSVG=<rsvg-convert> -DSVG=<file.svg> -DSIZE=<pixels> -DOUT=<file.h> -P icon.cmake")
    endif()
endforeach()
if(NOT SIZE MATCHES "^[1-9][0-9]*$" OR SIZE GREATER 1024)
    message(FATAL_ERROR "icon.cmake: SIZE=${SIZE} is not a whole number of pixels from 1 to 1024")
endif()
set(png ${OUT}.png)
execute_process(COMMAND ${RSVG} -w ${SIZE} -h ${SIZE} -f png -o ${png} ${SVG}
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "icon.cmake: ${RSVG} could not draw ${SVG} (exit ${rc}): ${err}")
endif()
file(READ ${png} hex HEX)
string(LENGTH "${hex}" n)
math(EXPR bytes "${n} / 2")
# 16 bytes a line
string(REGEX REPLACE "([0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f])"
    "\\1\n" hex "${hex}")
string(REGEX REPLACE "([0-9a-f][0-9a-f])" "0x\\1," hex "${hex}")
get_filename_component(svg_name ${SVG} NAME)
set(text "/* ${svg_name} drawn at ${SIZE}x${SIZE} as PNG, ${bytes} bytes (cmake/icon.cmake) */\n")
string(APPEND text "static const unsigned char xspe_icon_png[] = {\n${hex}\n};\n")
# written only when it changed, so nothing is compiled again otherwise
set(old "")
if(EXISTS ${OUT})
    file(READ ${OUT} old)
endif()
if(NOT old STREQUAL text)
    file(WRITE ${OUT} "${text}")
endif()
file(REMOVE ${png})
