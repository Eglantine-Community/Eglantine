// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>

#include "video_core/vulkan_common/amd_legacy_gcn.h"

namespace {

using Vulkan::DriverPipelineWorkerCount;
using Vulkan::IsAmdLegacyGcnDevice;

constexpr u32 AMD_VENDOR = 0x1002;
constexpr u32 NVIDIA_VENDOR = 0x10DE;

}

TEST_CASE("AMD legacy GCN detection covers Polaris device IDs on AMD drivers",
          "[video_core][amd_legacy_gcn]") {
    REQUIRE(IsAmdLegacyGcnDevice(true, true, AMD_VENDOR, 0x67DF, true));
    REQUIRE(IsAmdLegacyGcnDevice(true, true, AMD_VENDOR, 0x67C0, true));
    REQUIRE(IsAmdLegacyGcnDevice(true, true, AMD_VENDOR, 0x699F, true));
    REQUIRE(IsAmdLegacyGcnDevice(true, true, AMD_VENDOR, 0x6FDF, true));
    REQUIRE_FALSE(IsAmdLegacyGcnDevice(true, true, AMD_VENDOR, 0x67BF, true));
    REQUIRE_FALSE(IsAmdLegacyGcnDevice(true, true, AMD_VENDOR, 0x69A0, true));
}

TEST_CASE("AMD legacy GCN detection falls back to missing shader float16",
          "[video_core][amd_legacy_gcn]") {
    REQUIRE(IsAmdLegacyGcnDevice(true, true, AMD_VENDOR, 0x731F, false));
    REQUIRE_FALSE(IsAmdLegacyGcnDevice(true, true, AMD_VENDOR, 0x73BF, true));
}

TEST_CASE("AMD legacy GCN detection excludes RADV and non-AMD devices",
          "[video_core][amd_legacy_gcn]") {
    REQUIRE_FALSE(IsAmdLegacyGcnDevice(false, true, AMD_VENDOR, 0x67DF, false));
    REQUIRE_FALSE(IsAmdLegacyGcnDevice(true, false, NVIDIA_VENDOR, 0x67DF, false));
    REQUIRE_FALSE(IsAmdLegacyGcnDevice(true, false, AMD_VENDOR, 0x2882, true));
}

TEST_CASE("Driver pipeline workers cap legacy GCN and broken parallel compiling",
          "[video_core][amd_legacy_gcn]") {
    REQUIRE(DriverPipelineWorkerCount(false, false, 15) == 15);
    REQUIRE(DriverPipelineWorkerCount(false, true, 15) == 2);
    REQUIRE(DriverPipelineWorkerCount(false, true, 1) == 1);
    REQUIRE(DriverPipelineWorkerCount(true, false, 15) == 1);
    REQUIRE(DriverPipelineWorkerCount(true, true, 15) == 1);
}
