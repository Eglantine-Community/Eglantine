// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from https://github.com/zortos293/Lichii/commit/8647c146b5ac6d0ad4e4dedd4ab880e13e7692eb

#pragma once

#include <chrono>

#include "common/common_types.h"

namespace Kernel {

class YieldBackoff {
public:
    static constexpr u32 NoOpYieldStreak = 64;
    static constexpr auto NoOpYieldBackoff = std::chrono::microseconds{50};

    [[nodiscard]] bool Note(bool no_op_yield, const void* thread) noexcept {
        if (!no_op_yield || thread != streak_thread) {
            streak_thread = thread;
            streak = 0;
            return false;
        }
        if (streak < NoOpYieldStreak) {
            ++streak;
        }
        return streak == NoOpYieldStreak;
    }

private:
    const void* streak_thread{};
    u32 streak{};
};

}
