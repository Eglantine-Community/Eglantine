// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <chrono>
#include <fstream>
#include <string>
#include <thread>

#include <catch2/catch_test_macros.hpp>
#include <vulkan/vulkan_core.h>

#include "tests/temp_path.h"
#include "tests/nvn/hitch_capture.h"
#include "video_core/nvn/hitch_trace.h"
#include "video_core/renderer_vulkan/present/present_timing_capture.h"

TEST_CASE("Host present capture preserves actual and real-only intervals", "[present-timing]") {
    using namespace std::chrono_literals;
    using Vulkan::PresentTimingCapture;

    const Tests::TempDir temporary{"present-timing"};
    const auto file = temporary.Path() / "presents.csv";
    PresentTimingCapture capture{file};
    REQUIRE(capture.IsOpen());

    const PresentTimingCapture::Clock::time_point start{1'000ms};
    capture.Record(start, false, 200);
    capture.Record(start + 15ms, true, 201);
    capture.Record(start + 65ms, true, 202);
    capture.Record(start + 70ms, false, 203);
    capture.Record(start + 123ms, false, 0);
    const auto status = capture.Finish();
    CHECK(status.presents == 5);
    CHECK(status.dropped == 0);
    CHECK(status.over_50 == 1);
    CHECK(status.real_over_50 == 2);
    CHECK_FALSE(status.write_failed);

    std::ifstream csv{file};
    std::string line;
    REQUIRE(std::getline(csv, line));
    CHECK(line.starts_with("event,steady_ns,unix_ns,sequence,kind,"));
    REQUIRE(std::getline(csv, line));
    CHECK(line.starts_with("start,"));
    for (const char* expected : {"present,1000000000,,1,real,,,0,0,0,200",
                                 "present,1015000000,,2,generated,15000000,,0,0,0,",
                                 "present,1065000000,,3,generated,50000000,,0,0,0,",
                                 "present,1070000000,,4,real,5000000,70000000,0,0,1,203",
                                 "present,1123000000,,5,real,53000000,53000000,0,1,2,",
                                 "end,,,5,,,,0,1,2,"}) {
        REQUIRE(std::getline(csv, line));
        CHECK(line == expected);
    }
    CHECK_FALSE(std::getline(csv, line));
}

TEST_CASE("Present handoff records retain separate host lanes and recycled frame generations",
          "[present-timing]") {
    namespace Hitch = VideoCommon::Nvn::Hitch;
    Tests::HitchCapture capture{true};
    const u64 presenter = Hitch::NewId();
    const u64 recorder = Hitch::NewId();
    const u64 swapchain = Hitch::NewId();
    constexpr u64 timestamp = 1'000'000;

    Hitch::EmitAt(timestamp, Hitch::PresentPush, presenter, 1, 100, recorder, 0, 1, 1, 1);
    Hitch::EmitAt(timestamp, Hitch::PresentNotifyBegin, presenter, 1);
    Hitch::EmitAt(timestamp, Hitch::PresentNotifyEnd, presenter, 1);
    Hitch::EmitAt(timestamp, Hitch::PresentUnlockBegin, presenter, 1);
    std::jthread consumer{[=] {
        Hitch::RegisterLane();
        Hitch::EmitAt(timestamp, Hitch::PresentWaitEnter, presenter, 1, 1, 1);
        Hitch::EmitAt(timestamp, Hitch::PresentWaitReturn, presenter, 1, true, 1, 1);
        Hitch::EmitAt(timestamp, Hitch::PresentPop, presenter, 1, 1, 0, 1);
        Hitch::EmitAt(timestamp, Hitch::PresentWsiResult, presenter, 1, 1, swapchain, 1, 0);
    }};
    consumer.join();
    Hitch::EmitAt(timestamp + 1, Hitch::PresentUnlockEnd, presenter, 1);
    Hitch::EmitAt(timestamp + 2, Hitch::PresentPush, presenter, 2, 101, recorder, 0, 2, 1, 0);
    Hitch::EmitAt(timestamp + 3, Hitch::PresentWsiResult, presenter, 2, 2, swapchain, 1,
                  static_cast<u32>(VK_ERROR_SURFACE_LOST_KHR));

    const auto records = capture.Finish();
    const auto read = [&](u16 event, u64 ordinal) -> Tests::HitchRecord {
        for (const auto& row : records) {
            if (row.event == event && row.payload[0] == presenter && row.payload[1] == ordinal) {
                return row;
            }
        }
        FAIL("missing present trace fixture record");
        return {};
    };
    const auto push = read(Hitch::PresentPush, 1);
    const auto notify = read(Hitch::PresentNotifyBegin, 1);
    const auto pop = read(Hitch::PresentPop, 1);
    const auto unlock_end = read(Hitch::PresentUnlockEnd, 1);
    CHECK(push.ns == pop.ns);
    CHECK(push.lane != pop.lane);
    CHECK(push.lane == notify.lane);
    CHECK(push.ordinal < notify.ordinal);
    CHECK(pop.ns < unlock_end.ns);
    CHECK(push.payload[4] == read(Hitch::PresentPush, 2).payload[4]);
    CHECK(push.payload[5] != read(Hitch::PresentPush, 2).payload[5]);
    CHECK(read(Hitch::PresentWsiResult, 1).payload[2] != read(Hitch::PresentWsiResult, 2).payload[2]);
    CHECK(read(Hitch::PresentWsiResult, 2).payload[5] != 0);
}
