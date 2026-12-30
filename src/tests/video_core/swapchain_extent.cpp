// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <limits>

#include <catch2/catch_test_macros.hpp>

#include "video_core/renderer_vulkan/vk_swapchain.h"

namespace {

VkSurfaceCapabilitiesKHR Capabilities(VkExtent2D current, VkExtent2D max) {
    VkSurfaceCapabilitiesKHR capabilities{};
    capabilities.currentExtent = current;
    capabilities.minImageExtent = {1, 1};
    capabilities.maxImageExtent = max;
    return capabilities;
}

void CheckExtent(const VkSurfaceCapabilitiesKHR& capabilities, u32 width, u32 height) {
    const VkExtent2D extent = Vulkan::ChooseSwapExtent(capabilities, 2560, 1440);
    CHECK(extent.width == width);
    CHECK(extent.height == height);
}

}

TEST_CASE("A surface without a size yet uses the requested swapchain extent", "[swapchain]") {
    CheckExtent(Capabilities({0, 0}, {16384, 16384}), 2560, 1440);
    CheckExtent(Capabilities({0, 0}, {1920, 1080}), 1920, 1080);
}

TEST_CASE("A surface with a size dictates the swapchain extent", "[swapchain]") {
    CheckExtent(Capabilities({1280, 720}, {16384, 16384}), 1280, 720);
}

TEST_CASE("A surface that leaves the size to the swapchain uses the requested extent",
          "[swapchain]") {
    constexpr u32 undefined = std::numeric_limits<u32>::max();
    CheckExtent(Capabilities({undefined, undefined}, {16384, 16384}), 2560, 1440);
}
