# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

if (NOT LINUX OR ANDROID OR NOT ARCHITECTURE_x86_64 OR CMAKE_CROSSCOMPILING)
    message(FATAL_ERROR "ScarletNX currently requires a native x86-64 Linux build")
endif()

include(ExternalProject)
include(GNUInstallDirs)
find_package(Threads REQUIRED)
find_program(SCARLETNX_CLANG NAMES clang REQUIRED)
find_program(SCARLETNX_CLANGXX NAMES clang++ REQUIRED)
find_program(SCARLETNX_PATCH NAMES patch REQUIRED)
set(snx_prefix "${PROJECT_BINARY_DIR}/scarletnx")
set(snx_build "${snx_prefix}/build")
set(snx_source "${snx_prefix}/source")
set(snx_archive "${snx_build}/recompiler/${CMAKE_STATIC_LIBRARY_PREFIX}scarletnx-recompiler${CMAKE_STATIC_LIBRARY_SUFFIX}")
set(snx_patches "${PROJECT_SOURCE_DIR}/externals/scarletnx")
set(snx_build_patch "${snx_patches}/sail-build.patch")
set(snx_fastmem_patch "${snx_patches}/sail-fastmem.patch")
set(snx_loader_patch "${snx_patches}/sail-loader.patch")
set(snx_prune_helpers_patch "${snx_patches}/sail-prune-helpers.patch")
set(snx_unit_cache_patch "${snx_patches}/sail-unit-cache.patch")

# Only the CPU library uses Clang; the rest of Eglantine retains its selected compiler.
ExternalProject_Add(scarletnx-project
    PREFIX "${snx_prefix}"
    SOURCE_DIR "${snx_source}"
    BINARY_DIR "${snx_build}"
    URL https://codeload.github.com/scarletnx/ScarletNX/tar.gz/f9becbd7c15e9ef8e504db0ac863556172d04166
    URL_HASH SHA512=8c80b2876b51c2db7f2d303315f59de5545c46c14b068f95fd75d2d9b51cc280f927abb68e609e93f32c1abac16f2951bbe3e3ceb9c5215adb3ce9bc89f6baea
    PATCH_COMMAND "${SCARLETNX_PATCH}" --batch --forward --fuzz=0 -p1 -i "${snx_build_patch}"
          COMMAND "${SCARLETNX_PATCH}" --batch --forward --fuzz=0 -p1 -i "${snx_fastmem_patch}"
          COMMAND "${SCARLETNX_PATCH}" --batch --forward --fuzz=0 -p1 -i "${snx_loader_patch}"
          COMMAND "${SCARLETNX_PATCH}" --batch --forward --fuzz=0 -p1 -i "${snx_prune_helpers_patch}"
          COMMAND "${SCARLETNX_PATCH}" --batch --forward --fuzz=0 -p1 -i "${snx_unit_cache_patch}"
    CMAKE_GENERATOR "${CMAKE_GENERATOR}"
    LIST_SEPARATOR |
    CMAKE_ARGS
        -DCMAKE_BUILD_TYPE=Release
        -DCMAKE_C_COMPILER=${SCARLETNX_CLANG}
        -DCMAKE_CXX_COMPILER=${SCARLETNX_CLANGXX}
        "-DCMAKE_C_COMPILER_LAUNCHER=$<JOIN:${CMAKE_C_COMPILER_LAUNCHER},|>"
        -DSNX_SAIL_X64=ON
        -DSNX_BUILD_NX=OFF
        -DSNX_BUILD_GNUABI=OFF
        -DSNX_BUILD_3DS=OFF
        -DSNX_BUILD_VITA=OFF
        -DSNX_BUILD_AGB=OFF
        -DSNX_BUILD_NDS=OFF
        -DSNX_BUILD_ANDROID=OFF
        -DSNX_BUILD_GUI=OFF
        -DSNX_BUILD_TESTING=OFF
        -DSNX_DEPLOY=OFF
    BUILD_COMMAND "${CMAKE_COMMAND}" --build <BINARY_DIR> --config Release --parallel 2
                  --target scarletnx-recompiler
    BUILD_BYPRODUCTS "${snx_archive}"
    INSTALL_COMMAND "")
# Re-extract before applying an updated patch to avoid patching an already modified tree.
ExternalProject_Add_StepDependencies(scarletnx-project download
    "${snx_build_patch}" "${snx_fastmem_patch}" "${snx_loader_patch}" "${snx_prune_helpers_patch}"
    "${snx_unit_cache_patch}")

add_library(ScarletNX::recompiler STATIC IMPORTED GLOBAL)
set_target_properties(ScarletNX::recompiler PROPERTIES
    IMPORTED_LOCATION "${snx_archive}"
    INTERFACE_LINK_LIBRARIES "Threads::Threads;${CMAKE_DL_LIBS};m")
add_dependencies(ScarletNX::recompiler scarletnx-project)

set(SCARLETNX_INCLUDE_DIRS "${snx_build}/recompiler/include;${snx_source}/src")
install(FILES "${snx_source}/LICENSE" DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/eglantine/scarletnx")
