# SPDX-License-Identifier: GPL-3.0-or-later
# ctil for the building machine, the project a cross build makes with the building machine's C compiler
# (tools/ctil/host.cmake, docs/ctil.md "Cross builds"): tools/ctil as the native build makes it, its three
# stages, with the C options of the build's own (CMakeLists.txt) and none of its tests.
cmake_minimum_required(VERSION 3.28)
project(xspe_host_ctil LANGUAGES C)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    # ctil evaluates the whole description at build time: build it optimised
    set(CMAKE_BUILD_TYPE RelWithDebInfo CACHE STRING "Build type" FORCE)
endif()
set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
# this machine's CPU, where its compiler takes -march=native (it runs only here)
include(CheckCCompilerFlag)
check_c_compiler_flag("-march=native -mtune=native" XSPE_HOST_CTIL_NATIVE)
if(XSPE_HOST_CTIL_NATIVE)
    add_compile_options(-march=native -mtune=native)
endif()
# float operations one rounding each, as in the build's own ctil (docs/float.md)
add_compile_options(-ffp-contract=off)
set(XSPE_ENABLE_TESTING OFF)
set(XSPE_TOOLS_CC cc)
# tools/ctil names the tree's files from PROJECT_SOURCE_DIR, the build's own project's: the tree here too
cmake_path(GET CMAKE_CURRENT_SOURCE_DIR PARENT_PATH xspe_host_ctil_dir)
cmake_path(GET xspe_host_ctil_dir PARENT_PATH PROJECT_SOURCE_DIR)
cmake_path(GET PROJECT_SOURCE_DIR PARENT_PATH PROJECT_SOURCE_DIR)
add_subdirectory(${xspe_host_ctil_dir} ctil)
