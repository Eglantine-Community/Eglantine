// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/common_types.h"
#include "video_core/renderer_vulkan/pipeline_eviction_policy.h"

namespace {

using Vulkan::DefaultKeptPipelines;
using Vulkan::KeptPipelinesForMemory;
using Vulkan::PipelinesToEvict;

TEST_CASE("No pipelines are evicted at or under the kept limit",
          "[video_core][pipeline_eviction]") {
    std::vector<u64> last_uses(1900);
    for (size_t i = 0; i < last_uses.size(); ++i) {
        last_uses[i] = i + 1;
    }
    REQUIRE(PipelinesToEvict(last_uses, 1900, DefaultKeptPipelines).empty());
    REQUIRE(PipelinesToEvict(last_uses, DefaultKeptPipelines, DefaultKeptPipelines).empty());
    REQUIRE(PipelinesToEvict({}, 0, DefaultKeptPipelines).empty());
}

TEST_CASE("Past the kept limit the oldest pipelines are evicted down to it",
          "[video_core][pipeline_eviction]") {
    std::vector<u64> last_uses(5000);
    for (size_t i = 0; i < last_uses.size(); ++i) {
        last_uses[i] = 10'000 - i;
    }
    const auto evicted = PipelinesToEvict(last_uses, 5000, DefaultKeptPipelines);
    REQUIRE(evicted.size() == 5000 - DefaultKeptPipelines);
    for (size_t i = 0; i < evicted.size(); ++i) {
        REQUIRE(evicted[i] == last_uses.size() - 1 - i);
    }
}

TEST_CASE("Never-used prebuilt pipelines are evicted first and ties keep order",
          "[video_core][pipeline_eviction]") {
    const std::vector<u64> last_uses{500, 0, 200, 0, 900};
    REQUIRE(PipelinesToEvict(last_uses, 7, 4) == std::vector<size_t>{1, 3, 2});
}

TEST_CASE("Recently used pipelines count toward the limit but are not selected",
          "[video_core][pipeline_eviction]") {
    const std::vector<u64> last_uses{1, 2, 3};
    REQUIRE(PipelinesToEvict(last_uses, 4100, DefaultKeptPipelines) ==
            std::vector<size_t>{0, 1, 2});
}

TEST_CASE("The kept pipeline limit is a quarter of host RAM", "[video_core][pipeline_eviction]") {
    constexpr u64 GiB = u64{1} << 30;
    REQUIRE(KeptPipelinesForMemory(0) == DefaultKeptPipelines);
    REQUIRE(KeptPipelinesForMemory(4 * GiB) == 3495);
    REQUIRE(KeptPipelinesForMemory(8 * GiB) == 6990);
    REQUIRE(KeptPipelinesForMemory(16 * GiB) == 13981);
    REQUIRE(KeptPipelinesForMemory(32 * GiB) == 27962);
}

}
