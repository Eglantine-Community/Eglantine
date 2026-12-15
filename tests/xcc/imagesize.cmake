# SPDX-License-Identifier: GPL-3.0-or-later
# The image file xcc --image wrote for a program with large objects that
# nothing initialises is smaller than MAX bytes: they take no words in it
# (tools/xcc/README.md, the zeroed bytes after the words).
# cmake -DIMAGE=f.bin -DMAX=N -P imagesize.cmake
cmake_minimum_required(VERSION 3.28)
file(SIZE ${IMAGE} size)
if(size GREATER_EQUAL ${MAX})
    message(FATAL_ERROR "${IMAGE} has ${size} bytes, ${MAX} or more: its zeroed objects took words")
endif()
message(STATUS "${IMAGE}: ${size} bytes, under ${MAX}")
