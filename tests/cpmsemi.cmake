# SPDX-License-Identifier: GPL-3.0-or-later
# cmake_cpm_semicolon: cpm_download (cmake/cpmutil/CPMUtil.cmake) fetches a URL with ";" in it, as a gitweb
# blob_plain URL of cpmfile.json has (binutils-a29k-opc, binutils-nios2-*), whole and not cut into a list.
#   cmake -DSRC=<source tree> -DBIN=<scratch folder> -P tests/cpmsemi.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${BIN})
file(MAKE_DIRECTORY "${BIN}/a;b")
file(WRITE "${BIN}/a;b/in.txt" "the bytes of a file at a path with a semicolon\n")
file(SHA512 "${BIN}/a;b/in.txt" hash)
set(CPMUTIL_ROOT ${BIN})
list(APPEND CMAKE_MODULE_PATH ${SRC}/cmake/cpmutil)
include(CPMUtil)
cpm_download("file://${BIN}/a;b/in.txt" "${BIN}/out;x.txt" "${hash}")
file(SHA512 "${BIN}/out;x.txt" got)
if(NOT got STREQUAL hash)
    message(FATAL_ERROR "cpm_download wrote other bytes")
endif()
message("PASS")
