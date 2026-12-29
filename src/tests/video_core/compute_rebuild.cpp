// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>

#include "video_core/renderer_vulkan/vk_pipeline_cache.h"

TEST_CASE("Compute rebuild decisions defer an unbuilt asynchronous candidate",
          "[video_core][vulkan][compute_rebuild]") {
    using Vulkan::ComputeRebuildDecision;
    using Vulkan::DecideComputeRebuild;
    CHECK(DecideComputeRebuild(true, false, false, true) == ComputeRebuildDecision::Defer);
    CHECK(DecideComputeRebuild(true, true, true, true) == ComputeRebuildDecision::Replace);
    CHECK(DecideComputeRebuild(true, false, false, false) == ComputeRebuildDecision::Replace);
}

TEST_CASE("Compute rebuild decisions reject a built candidate without a host pipeline",
          "[video_core][vulkan][compute_rebuild]") {
    using Vulkan::ComputeRebuildDecision;
    using Vulkan::DecideComputeRebuild;
    CHECK(DecideComputeRebuild(true, true, false, true) == ComputeRebuildDecision::Reject);
    CHECK(DecideComputeRebuild(true, true, false, false) == ComputeRebuildDecision::Reject);
    CHECK(DecideComputeRebuild(true, true, true, false) == ComputeRebuildDecision::Replace);
}

TEST_CASE("Compute rebuild decisions install a candidate when no working pipeline exists",
          "[video_core][vulkan][compute_rebuild]") {
    using Vulkan::ComputeRebuildDecision;
    using Vulkan::DecideComputeRebuild;
    CHECK(DecideComputeRebuild(false, false, false, true) == ComputeRebuildDecision::Replace);
    CHECK(DecideComputeRebuild(false, false, false, false) == ComputeRebuildDecision::Replace);
    CHECK(DecideComputeRebuild(false, true, false, true) == ComputeRebuildDecision::Replace);
    CHECK(DecideComputeRebuild(false, true, true, true) == ComputeRebuildDecision::Replace);
}
