// SPDX-FileCopyrightText: Copyright 2027 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <cstdint>
#include <span>
#include <string>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "input_common/drivers/renhdrum_pad.h"

namespace {

using InputCommon::ExpireXboxDirectTriggers;
using InputCommon::FilterRenHDrumOptions;
using InputCommon::IsRenHDrumAbiCompatible;
using InputCommon::RenHDrumCandidateOutcome;
using InputCommon::RenHDrumLoadInfo;
using InputCommon::RenHDrumLoadStatus;
using InputCommon::RenHDrumOptionFlagLegacy;
using InputCommon::RenHDrumOptionFlagNeedsGameAudio;
using InputCommon::RenHDrumOptionFlagNeedsGameLayer;
using InputCommon::RenHDrumRawOption;
using InputCommon::ResolveRenHDrumLoadInfo;
using InputCommon::XboxDirectHoldUs;

}

TEST_CASE("RenHDrum load resolution reports Missing when no library opens",
          "[input_common][renhdrum]") {
    const RenHDrumLoadInfo empty = ResolveRenHDrumLoadInfo({}, 0x000801u);
    CHECK(empty.status == RenHDrumLoadStatus::Missing);
    CHECK(empty.found_version == 0u);
    CHECK(empty.required_version == 0x000801u);

    const std::array<RenHDrumCandidateOutcome, 2> missing_candidates{{
        {.opened = false},
        {.opened = false},
    }};
    const RenHDrumLoadInfo missing = ResolveRenHDrumLoadInfo(missing_candidates, 0x000903u);
    CHECK(missing.status == RenHDrumLoadStatus::Missing);
    CHECK(missing.found_version == 0u);
    CHECK(missing.required_version == 0x000903u);
}

TEST_CASE("RenHDrum load resolution reports Incompatible on ABI mismatch or missing symbols",
          "[input_common][renhdrum]") {
    CHECK_FALSE(IsRenHDrumAbiCompatible(0x000800u, 0x000801u));
    CHECK_FALSE(IsRenHDrumAbiCompatible(0x010000u, 0x000903u));
    CHECK(IsRenHDrumAbiCompatible(0x000903u, 0x000903u));
    CHECK(IsRenHDrumAbiCompatible(0x000904u, 0x000903u));

    const std::array<RenHDrumCandidateOutcome, 1> older_patch{{
        {
            .opened = true,
            .has_version_symbol = true,
            .version = 0x000800u,
            .has_required_symbols = true,
            .has_matching_layout = true,
        },
    }};
    const RenHDrumLoadInfo older = ResolveRenHDrumLoadInfo(older_patch, 0x000801u);
    CHECK(older.status == RenHDrumLoadStatus::Incompatible);
    CHECK(older.found_version == 0x000800u);
    CHECK(older.required_version == 0x000801u);

    const std::array<RenHDrumCandidateOutcome, 1> missing_version{{
        {
            .opened = true,
            .has_version_symbol = false,
        },
    }};
    const RenHDrumLoadInfo no_version = ResolveRenHDrumLoadInfo(missing_version, 0x000903u);
    CHECK(no_version.status == RenHDrumLoadStatus::Incompatible);
    CHECK(no_version.found_version == 0u);
    CHECK(no_version.required_version == 0x000903u);

    const std::array<RenHDrumCandidateOutcome, 2> missing_functions{{
        {
            .opened = true,
            .has_version_symbol = true,
            .version = 0x000903u,
            .has_required_symbols = false,
        },
        {.opened = false},
    }};
    const RenHDrumLoadInfo no_funcs = ResolveRenHDrumLoadInfo(missing_functions, 0x000903u);
    CHECK(no_funcs.status == RenHDrumLoadStatus::Incompatible);
    CHECK(no_funcs.found_version == 0x000903u);
    CHECK(no_funcs.required_version == 0x000903u);
}

TEST_CASE("RenHDrum load resolution reports Loaded when a compatible candidate succeeds",
          "[input_common][renhdrum]") {
    const std::array<RenHDrumCandidateOutcome, 3> candidates{{
        {.opened = false},
        {
            .opened = true,
            .has_version_symbol = true,
            .version = 0x000800u,
            .has_required_symbols = true,
            .has_matching_layout = true,
        },
        {
            .opened = true,
            .has_version_symbol = true,
            .version = 0x000903u,
            .has_required_symbols = true,
            .has_matching_layout = true,
        },
    }};
    const RenHDrumLoadInfo loaded = ResolveRenHDrumLoadInfo(candidates, 0x000903u);
    CHECK(loaded.status == RenHDrumLoadStatus::Loaded);
    CHECK(loaded.found_version == 0x000903u);
    CHECK(loaded.required_version == 0x000903u);
}

TEST_CASE("RenHDrum load resolution rejects a structure layout mismatch",
          "[input_common][renhdrum]") {
    const std::array<RenHDrumCandidateOutcome, 2> candidates{{
        {
            .opened = true,
            .has_version_symbol = true,
            .version = 0x000904u,
            .has_required_symbols = true,
            .has_matching_layout = false,
        },
        {
            .opened = true,
            .has_version_symbol = true,
            .version = 0x000903u,
            .has_required_symbols = true,
            .has_matching_layout = true,
        },
    }};
    const RenHDrumLoadInfo rejected =
        ResolveRenHDrumLoadInfo(std::span{candidates}.first(1), 0x000903u);
    CHECK(rejected.status == RenHDrumLoadStatus::Incompatible);
    CHECK(rejected.found_version == 0x000904u);

    const RenHDrumLoadInfo next = ResolveRenHDrumLoadInfo(candidates, 0x000903u);
    CHECK(next.status == RenHDrumLoadStatus::Loaded);
    CHECK(next.found_version == 0x000903u);
}

TEST_CASE("RenHDrum direct trigger rumble expires when samples stop",
          "[input_common][renhdrum]") {
    constexpr std::array<std::uint16_t, 2> levels{10000, 20000};
    constexpr std::array<std::uint16_t, 2> silent{0, 0};
    constexpr std::int64_t sample_us = 5'000'000;
    CHECK(ExpireXboxDirectTriggers(levels, sample_us, sample_us) == levels);
    CHECK(ExpireXboxDirectTriggers(levels, sample_us, sample_us - 1) == levels);
    CHECK(ExpireXboxDirectTriggers(levels, sample_us, sample_us + XboxDirectHoldUs - 1) == levels);
    CHECK(ExpireXboxDirectTriggers(levels, sample_us, sample_us + XboxDirectHoldUs) == silent);
    CHECK(ExpireXboxDirectTriggers(levels, sample_us, sample_us + 6'000'000) == silent);
}

TEST_CASE("FilterRenHDrumOptions preserves parent keys after filtering rows",
          "[input_common][renhdrum]") {
    const std::array<RenHDrumRawOption, 9> raw{{
        {.key = "enable_hd_rumble", .label = "HD Rumble", .kind = 0, .def = 1, .devices = 7u, .requires_row = -1, .flags = 0u},
        {.key = "dualsense_hd_triggers", .label = "HD Triggers", .kind = 0, .def = 1, .devices = 2u, .requires_row = 0, .flags = RenHDrumOptionFlagNeedsGameLayer},
        {.key = "legacy_row", .label = "Legacy", .kind = 0, .def = 1, .devices = 2u, .requires_row = 0, .flags = RenHDrumOptionFlagLegacy},
        {.key = "xbox_enabled", .label = "HD Rumble on Xbox", .kind = 0, .def = 1, .devices = 4u, .requires_row = -1, .flags = 0u},
        {.key = "dualsense_game_sounds", .label = "Game sounds", .kind = 0, .def = 1, .devices = 2u, .requires_row = 0, .flags = RenHDrumOptionFlagNeedsGameAudio},
        {.key = "xbox_trigger_rumble", .label = "Trigger rumble", .kind = 0, .def = 0, .devices = 4u, .requires_row = 3, .flags = 0u},
        {.key = "trigger_strength", .label = "Trigger strength", .kind = 1, .min = 0, .max = 125, .step = 25, .def = 100, .devices = 6u, .requires_row = -1, .flags = 0u},
        {.key = "trigger_sensitivity", .label = "Trigger sensitivity", .choices = "Low|Normal|High", .kind = 2, .min = 0, .max = 2, .step = 1, .def = 1, .devices = 6u, .tier = 1, .requires_row = 6, .flags = 0u},
        {.key = "out_of_range_parent", .label = "Out of range", .kind = 0, .def = 0, .devices = 4u, .requires_row = 99, .flags = 0u},
    }};

    const auto filtered = FilterRenHDrumOptions(raw);
    REQUIRE(filtered.size() == 6u);
    CHECK(filtered[0].key == "enable_hd_rumble");
    CHECK(filtered[0].requires_key.empty());
    CHECK(filtered[1].key == "xbox_enabled");
    CHECK(filtered[1].requires_key.empty());
    CHECK(filtered[2].key == "xbox_trigger_rumble");
    CHECK(filtered[2].requires_key == "xbox_enabled");
    CHECK(filtered[3].key == "trigger_strength");
    CHECK(filtered[3].requires_key.empty());
    CHECK(filtered[4].key == "trigger_sensitivity");
    CHECK(filtered[4].requires_key == "trigger_strength");
    CHECK(filtered[4].choices == std::vector<std::string>{"Low", "Normal", "High"});
    CHECK(filtered[5].key == "out_of_range_parent");
    CHECK(filtered[5].requires_key.empty());
}
