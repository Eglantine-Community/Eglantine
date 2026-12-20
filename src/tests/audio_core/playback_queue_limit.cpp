// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <memory>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "audio_core/sink/playback_queue_limit.h"
#include "audio_core/sink/sink_stream.h"
#include "core/core.h"

namespace {

using AudioCore::TargetSampleCount;
using AudioCore::Sink::ComputePlaybackQueueLimit;
using AudioCore::Sink::RenderCallbackDemand;
using AudioCore::Sink::SinkStream;
using AudioCore::Sink::StreamType;

class TestRenderStream final : public SinkStream {
public:
    explicit TestRenderStream(Core::System& system) : SinkStream{system, StreamType::Render} {
        device_channels = system_channels = 2;
        SetRingSize(4);
    }

    void Start(bool = false) override {
        paused = false;
    }

    void Stop() override {
        SignalPause();
    }
};

}

TEST_CASE("Renderer callback demand keeps its peak for two history windows", "[audio_core]") {
    RenderCallbackDemand demand;
    REQUIRE(demand.RequestFrames() == 0);
    demand.Observe(1024);
    REQUIRE(demand.RequestFrames() == 1024);

    for (u32 callback = 1; callback < RenderCallbackDemand::HistoryCallbacks; ++callback) {
        demand.Observe(240);
    }
    REQUIRE(demand.RequestFrames() == 1024);

    for (u32 callback = 0; callback < RenderCallbackDemand::HistoryCallbacks - 1; ++callback) {
        demand.Observe(240);
    }
    REQUIRE(demand.RequestFrames() == 1024);

    demand.Observe(240);
    REQUIRE(demand.RequestFrames() == 240);
}

TEST_CASE("Playback queue limit covers demand with reserve and caps", "[audio_core]") {
    constexpr std::size_t RingCapacity = 0x10000;
    REQUIRE(ComputePlaybackQueueLimit(0, TargetSampleCount, 2, RingCapacity, 4, 4) == 4);
    REQUIRE(ComputePlaybackQueueLimit(240, TargetSampleCount, 2, RingCapacity, 4, 4) == 4);
    REQUIRE(ComputePlaybackQueueLimit(1024, TargetSampleCount, 2, RingCapacity, 4, 4) == 6);
    REQUIRE(ComputePlaybackQueueLimit(1920, TargetSampleCount, 2, RingCapacity, 4, 4) == 9);
    REQUIRE(ComputePlaybackQueueLimit(100000, TargetSampleCount, 2, RingCapacity, 4, 4) == 64);
    REQUIRE(ComputePlaybackQueueLimit(100000, TargetSampleCount, 6, RingCapacity, 4, 4) == 40);
    REQUIRE(ComputePlaybackQueueLimit(100000, TargetSampleCount, 6, RingCapacity, 3, 0) == 44);
    REQUIRE(ComputePlaybackQueueLimit(0, TargetSampleCount, 2, 0, 4, 4) == 0);
    REQUIRE(ComputePlaybackQueueLimit(0, 0, 2, RingCapacity, 4, 4) == 0);
}

TEST_CASE("Render queue limit follows host callbacks and ages out", "[audio_core]") {
    Core::System system;
    auto stream = std::make_unique<TestRenderStream>(system);
    stream->Start();
    REQUIRE(stream->GetQueueLimit() == 4);

    std::vector<s16> large_callback(1024 * 2, 1);
    stream->ProcessAudioOutAndRender(large_callback, 1024);
    REQUIRE(stream->GetQueueLimit() == 6);

    std::array<s16, 240 * 2> small{};
    for (u32 callback = 1; callback < RenderCallbackDemand::HistoryCallbacks; ++callback) {
        stream->ProcessAudioOutAndRender(small, 240);
    }
    REQUIRE(stream->GetQueueLimit() == 6);

    for (u32 callback = 0; callback < RenderCallbackDemand::HistoryCallbacks - 1; ++callback) {
        stream->ProcessAudioOutAndRender(small, 240);
    }
    REQUIRE(stream->GetQueueLimit() == 6);

    stream->ProcessAudioOutAndRender(small, 240);
    REQUIRE(stream->GetQueueLimit() == 4);
}
