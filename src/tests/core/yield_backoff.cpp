// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <chrono>

#include <catch2/catch_test_macros.hpp>

#include "common/settings.h"
#include "core/hle/kernel/yield_backoff.h"

TEST_CASE("YieldBackoff sleeps after a streak of no-op yields", "[core][kernel]") {
    Kernel::YieldBackoff backoff;
    int thread_a{};
    int thread_b{};

    CHECK_FALSE(backoff.Note(true, &thread_a));
    for (u32 i = 1; i < Kernel::YieldBackoff::NoOpYieldStreak; ++i) {
        CHECK_FALSE(backoff.Note(true, &thread_a));
    }
    CHECK(backoff.Note(true, &thread_a));
    CHECK(backoff.Note(true, &thread_a));

    CHECK_FALSE(backoff.Note(false, &thread_a));
    CHECK_FALSE(backoff.Note(true, &thread_a));
    CHECK_FALSE(backoff.Note(true, &thread_b));

    CHECK_FALSE(Settings::values.yield_backoff.GetDefault());
    CHECK(Kernel::YieldBackoff::NoOpYieldBackoff == std::chrono::microseconds{50});
}
