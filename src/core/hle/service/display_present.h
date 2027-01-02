// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <atomic>
#include <chrono>

#include "common/common_types.h"
#include "common/frame_stats.h"
#include "common/nx2_sampler.h"
#include "common/settings.h"

namespace Core {
extern std::atomic<u64> g_nx2_present_count;
}

namespace Service::Nvnflinger {

[[nodiscard]] constexpr bool CountsDisplayPresent(bool switch2_program, bool new_game_picture) {
    return !switch2_program && new_game_picture;
}

inline void NoteDisplayPresent(bool new_game_picture) {
    const auto now = std::chrono::steady_clock::now();
    if (!CountsDisplayPresent(Settings::CurrentProgramIsSwitch2(), new_game_picture)) {
        Common::FrameStats::NoteGuestPresent(now);
        return;
    }
    Core::g_nx2_present_count.fetch_add(1, std::memory_order_relaxed);
    Nx2Sampler::NotePresent();
    Common::FrameStats::OnPresent(now);
}

}
