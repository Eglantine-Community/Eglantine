// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <chrono>

#include "common/common_types.h"

namespace Service::Nx2OotTime {

// Ocarina of Time's frame loop (main+0x6e6be0) computes each frame's delta as 60 / target fps and
// never looks at the clock, so everything runs in slow motion below that rate. The built-in patch
// in patch_manager.cpp makes the loop load the delta from a word in the zeros after .text, and the
// present path writes the measured frame time there.
inline constexpr u64 DeltaOffset = 0x3C461E0;
inline constexpr u64 LoadDeltaOffset = 0x3C461E4;
inline constexpr u64 ReturnOffset = 0x3C461E8;
inline constexpr u64 HookOffset = 0x6E6CC4;
inline constexpr u32 HookInstruction = 0x14D57D48; // b 0x3c461e4

/// The game's delta (1.0 = one 60th of a second) for the frame that follows a present.
///
/// The point of the patch is that the game advances by wall time whatever the renderer manages: at
/// 11 fps each present has to move the game 60 / 11 frames' worth, or play is in slow motion. So
/// there is no catch-up cap for genuinely slow frames - only a stall guard, because a shader
/// compile or a pause is not time the game should skip ahead by.
class FrameDelta {
public:
    using Clock = std::chrono::steady_clock;

    [[nodiscard]] float Update(Clock::time_point now) {
        if (last != Clock::time_point{}) {
            const float seconds = std::chrono::duration<float>(now - last).count();
            last = now;
            if (seconds > StallSeconds) {
                // Longer than any frame the game should try to catch up on: hold the previous rate
                // instead of jumping the game forward by the stall.
                return delta;
            }
            // The first frames start from one 60th of a second so the average eases in.
            average_seconds += (seconds - average_seconds) * Smoothing;
        }
        last = now;
        const float measured = std::clamp(average_seconds * 60.0f, 1.0f, MaxDelta);
        // Near 60 fps, keep the game's own fixed step instead of following timing jitter.
        delta = measured < SnapBelow ? 1.0f : measured;
        return delta;
    }

private:
    /// A frame longer than this is a stall (compile, pause, load), not slow gameplay. Kept well
    /// above a genuinely slow frame: at 2 fps a frame is 500 ms and must still count.
    static constexpr float StallSeconds = 2.0f;
    static constexpr float Smoothing = 0.125f;
    /// Sanity bound only: 2 fps and better reach real time, below that playback stays slow.
    static constexpr float MaxDelta = 30.0f;
    static constexpr float SnapBelow = 1.1f;

    Clock::time_point last{};
    float average_seconds = 1.0f / 60.0f;
    float delta = 1.0f;
};

} // namespace Service::Nx2OotTime
