// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>

#include "common/frame_stats.h"
#include "common/scope_exit.h"
#include "common/settings.h"
#include "core/core.h"
#include "core/hle/service/display_present.h"

using namespace Service::Nvnflinger;

TEST_CASE("Display present: a new game picture on the display counts for a Switch 1 program",
          "[core]") {
    const bool was_switch2 = Settings::CurrentProgramIsSwitch2();
    SCOPE_EXIT {
        Settings::SetCurrentProgramIsSwitch2(was_switch2);
    };
    Settings::SetCurrentProgramIsSwitch2(false);
    const u64 before = Core::g_nx2_present_count.load();
    NoteDisplayPresent(true);
    NoteDisplayPresent(true);
    REQUIRE(Core::g_nx2_present_count.load() == before + 2);
    NoteDisplayPresent(false);
    REQUIRE(Core::g_nx2_present_count.load() == before + 2);
}

TEST_CASE("Display present: a Switch 2 program is counted by its own present path only",
          "[core]") {
    const bool was_switch2 = Settings::CurrentProgramIsSwitch2();
    SCOPE_EXIT {
        Settings::SetCurrentProgramIsSwitch2(was_switch2);
    };
    Settings::SetCurrentProgramIsSwitch2(true);
    const u64 timed = Common::FrameStats::PresentCount();
    const u64 before = Core::g_nx2_present_count.load();
    NoteDisplayPresent(true);
    NoteDisplayPresent(false);
    REQUIRE(Core::g_nx2_present_count.load() == before);
    REQUIRE(Common::FrameStats::PresentCount() == timed + 2);
}
