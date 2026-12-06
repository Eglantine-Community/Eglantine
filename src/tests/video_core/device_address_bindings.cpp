// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <limits>
#include <string_view>

#include <catch2/catch_test_macros.hpp>

#include "video_core/vulkan_common/device_address_bindings.h"

namespace Vulkan {

TEST_CASE("Device fault lookup preserves aliasing and splits partial unbinds",
          "[video_core][device_address_bindings]") {
    DeviceAddressBindings tracker{8, 8};
    constexpr DeviceAddressBindings::Object pipeline{19, 11};
    constexpr DeviceAddressBindings::Object buffer{9, 11};
    tracker.Bind(pipeline, 0x1000, 0x100, false, "pipeline");
    tracker.Bind(buffer, 0x1040, 0x40, true, "buffer");
    tracker.RegisterPipeline(pipeline, {PipelineAddressKind::Graphics, 0x1234});

    const auto aligned = tracker.Find(0x1057, 0x40);
    CHECK(aligned.precision_valid);
    CHECK(aligned.first == 0x1040);
    CHECK(aligned.last == 0x107f);
    CHECK(aligned.active_matches == 2);

    tracker.Unbind(pipeline, 0x1040, 0x40);
    const auto hole = tracker.Find(0x1040, 1);
    REQUIRE(hole.active_matches == 1);
    CHECK(hole.active[0].object == buffer);
    CHECK(hole.active[0].internal);
    REQUIRE(hole.retired_matches == 1);
    CHECK(hole.retired[0].pipeline.key == 0x1234);
    CHECK(hole.retired[0].first == 0x1040);
    CHECK(hole.retired[0].last == 0x107f);
    CHECK(tracker.Find(0x103f, 1).active_matches == 1);
    CHECK(tracker.Find(0x1080, 1).active_matches == 1);
}

TEST_CASE("Device fault lookup separates retired and reused pipeline handles",
          "[video_core][device_address_bindings]") {
    DeviceAddressBindings tracker{8, 8};
    constexpr DeviceAddressBindings::Object pipeline{19, 7};
    tracker.Bind(pipeline, 0x2000, 0x10, false, "former");
    tracker.RegisterPipeline(pipeline, {PipelineAddressKind::Graphics, 0x1234});
    tracker.RetirePipeline(pipeline);

    tracker.Bind(pipeline, 0x2000, 0x10, false, "replacement");
    const auto reused = tracker.Find(0x2000, 1);
    REQUIRE(reused.active_matches == 1);
    CHECK(reused.active[0].pipeline.kind == PipelineAddressKind::Unknown);
    REQUIRE(reused.retired_matches == 1);
    CHECK(reused.retired[0].api_destroyed);
    CHECK(reused.retired[0].pipeline.key == 0x1234);
    CHECK(std::string_view{reused.retired[0].label.data()} == "former");

    tracker.RegisterPipeline(pipeline, {PipelineAddressKind::Compute, 0x5678});
    tracker.Bind(pipeline, 0x2040, 0x10, false, "");
    CHECK(tracker.Find(0x2000, 1).active[0].pipeline.key == 0x5678);
    CHECK(tracker.Find(0x2040, 1).active[0].pipeline.kind == PipelineAddressKind::Compute);
}

TEST_CASE("Device fault lookup bounds storage and tolerates invalid precision",
          "[video_core][device_address_bindings]") {
    DeviceAddressBindings tracker{2, 1};
    constexpr DeviceAddressBindings::Object first{9, 1};
    constexpr DeviceAddressBindings::Object second{9, 2};
    constexpr u64 end = (std::numeric_limits<u64>::max)();
    tracker.Bind(first, end - 7, 16, false, "");
    tracker.Bind(second, end - 4, 5, true, "");
    tracker.Bind({9, 3}, end - 1, 2, false, "");
    tracker.Unbind(first, end - 4, 2);
    tracker.Unbind(second, end - 4, 5);
    tracker.Unbind({9, 4}, end, 1);

    const auto result = tracker.Find(end, 3);
    CHECK_FALSE(result.precision_valid);
    CHECK(result.first == end);
    CHECK(result.last == end);
    CHECK(result.active_matches == 0);
    REQUIRE(result.retired_matches == 1);
    CHECK(result.retired[0].object == second);
    CHECK(result.dropped == 2);
    CHECK(result.retired_overwritten == 1);
    CHECK(result.unmatched_unbinds == 1);
}

} // namespace Vulkan
