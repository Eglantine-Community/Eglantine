// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <chrono>
#include <fstream>
#include <string>

#include <catch2/catch_test_macros.hpp>

#include "tests/temp_path.h"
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
