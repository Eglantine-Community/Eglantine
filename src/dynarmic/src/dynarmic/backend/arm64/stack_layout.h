// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// Adapted from https://github.com/zortos293/Lichii/commit/115ab2b87bc4968441a007b85f96fbac5af467a0

/* This file is part of the dynarmic project.
 * Copyright (c) 2022 MerryMage
 * SPDX-License-Identifier: 0BSD
 */

#pragma once

#include <array>

#include "common/common_types.h"

namespace Dynarmic::Backend::Arm64 {

#ifdef _MSC_VER
#    pragma warning(push)
#    pragma warning(disable : 4324)
#endif

constexpr std::size_t SpillCount = 64;

struct alignas(16) RSBEntry {
    u64 target;
    u64 code_ptr;
    u64 cache_generation;
};

constexpr std::size_t RSBCount = 8;
constexpr u64 RSBIndexMask = (RSBCount - 1) * sizeof(RSBEntry);

struct alignas(16) StackLayout {
    std::array<RSBEntry, RSBCount> rsb;

    std::array<std::array<u64, 2>, SpillCount> spill;

    u32 rsb_ptr;

    s64 cycles_to_run;

    u32 save_host_fpcr;

    bool check_bit;
};

#ifdef _MSC_VER
#    pragma warning(pop)
#endif

static_assert(sizeof(StackLayout) % 16 == 0);

}
