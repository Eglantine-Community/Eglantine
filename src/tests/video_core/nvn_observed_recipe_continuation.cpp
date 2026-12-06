// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>

#include "video_core/renderer_vulkan/nvn/nvn_observed_recipe_continuation.h"

namespace Vulkan::Nvn {
namespace {

using namespace std::chrono_literals;
using Continuation = ObservedRecipeContinuation;
using Decision = Continuation::Decision;

TEST_CASE("Observed recipe continuation yields to demand and preserves the next record",
          "[video_core][observed_recipes]") {
    const Continuation::Clock::time_point start{8s};
    Continuation next{start};
    std::stop_source stop;

    CHECK(next.Check(start, true, stop.get_token()) == Decision::Yield);
    REQUIRE(next.Check(start + 500ms, false, stop.get_token()) == Decision::Admit);
    // Demand arrived during translation. The candidate stays at the cursor for a later attempt.
    next.Complete(start + 500ms, start + 525ms, false, true);
    CHECK(next.Check(start + 525ms, false, stop.get_token()) == Decision::Yield);
    CHECK(next.Check(start + 675ms, true, stop.get_token()) == Decision::Yield);
    REQUIRE(next.Check(start + 675ms, false, stop.get_token()) == Decision::Admit);
    // An exact cached hit advances the cursor without throttling the cheap check.
    next.Complete(start + 675ms, start + 676ms, true, false);
    CHECK(next.Check(start + 676ms, false, stop.get_token()) == Decision::Admit);
}

TEST_CASE("Observed recipe continuation stops at explicit cancellation or a budget",
          "[video_core][observed_recipes]") {
    const Continuation::Clock::time_point start{8s};
    std::stop_source stop;

    SECTION("A paused continuation stops immediately") {
        Continuation next{start};
        CHECK(next.Check(start, true, stop.get_token()) == Decision::Yield);
        REQUIRE(stop.request_stop());
        CHECK(next.Check(start, true, stop.get_token()) == Decision::Stop);
    }
    SECTION("Pressure does not extend the wall deadline") {
        Continuation next{start};
        CHECK(next.Check(start + Continuation::WALL_BUDGET - 1ms, true, stop.get_token()) ==
              Decision::Yield);
        CHECK(next.Check(start + Continuation::WALL_BUDGET, false, stop.get_token()) ==
              Decision::Stop);
    }
    SECTION("Active work counts even when demand preempted it") {
        Continuation next{start};
        next.Complete(start, start + Continuation::WORK_BUDGET, false, true);
        CHECK(next.Check(start + Continuation::WORK_BUDGET, false, stop.get_token()) ==
              Decision::Stop);
    }
    SECTION("Cheap visits still have a record limit") {
        Continuation next{start};
        for (size_t i = 0; i < Continuation::MAX_VISITS; ++i) {
            next.Complete(start, start, true, false);
        }
        CHECK(next.Check(start, false, stop.get_token()) == Decision::Stop);
    }
}

} // namespace
} // namespace Vulkan::Nvn
