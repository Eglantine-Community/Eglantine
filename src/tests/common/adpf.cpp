// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <chrono>
#include <optional>

#include <catch2/catch_test_macros.hpp>

#include "common/adpf.h"

using Common::ADPF::PacedFrameIntervals;
using namespace std::chrono_literals;

TEST_CASE("ADPF: paced frames report the time between presents", "[adpf]") {
    PacedFrameIntervals intervals;
    const std::chrono::steady_clock::time_point start{1s};
    CHECK(intervals.Next(start, 33ms) == std::nullopt);
    CHECK(intervals.Next(start + 33ms, 33ms) == 33ms);
    CHECK(intervals.Next(start + 73ms, 33ms) == 40ms);
}

TEST_CASE("ADPF: a changed target starts a new interval", "[adpf]") {
    PacedFrameIntervals intervals;
    const std::chrono::steady_clock::time_point start{1s};
    REQUIRE(intervals.Next(start, 33ms) == std::nullopt);
    REQUIRE(intervals.Next(start + 33ms, 33ms) == 33ms);
    CHECK(intervals.Next(start + 66ms, 16ms) == std::nullopt);
    CHECK(intervals.Next(start + 82ms, 16ms) == 16ms);
}

TEST_CASE("ADPF: a pause is not reported as a slow frame", "[adpf]") {
    PacedFrameIntervals intervals;
    const std::chrono::steady_clock::time_point start{1s};
    REQUIRE(intervals.Next(start, 16ms) == std::nullopt);
    CHECK(intervals.Next(start + 64ms, 16ms) == 64ms);
    CHECK(intervals.Next(start + 10s, 16ms) == std::nullopt);
    CHECK(intervals.Next(start + 10s + 16ms, 16ms) == 16ms);
}

TEST_CASE("ADPF: unpaced frames report nothing", "[adpf]") {
    PacedFrameIntervals intervals;
    const std::chrono::steady_clock::time_point start{1s};
    REQUIRE(intervals.Next(start, 16ms) == std::nullopt);
    CHECK(intervals.Next(start + 16ms, 0ns) == std::nullopt);
    CHECK(intervals.Next(start + 32ms, 0ns) == std::nullopt);
    CHECK(intervals.Next(start + 48ms, 16ms) == std::nullopt);
    CHECK(intervals.Next(start + 64ms, 16ms) == 16ms);
}
