// SPDX-FileCopyrightText: Copyright 2027 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>

#include "common/memory_detect.h"

namespace Common {

enum class MemoryPressure { Normal, Low, Critical };

[[nodiscard]] constexpr MemoryPressure ClassifyMemoryPressure(const HostMemoryBudget& budget) {
    constexpr u64 MiB = u64{1} << 20;
    if (budget.known) {
        const u64 critical = std::clamp(budget.capacity / 10, 768 * MiB, 2048 * MiB);
        const u64 low = std::clamp(budget.capacity / 5, 2048 * MiB, 4096 * MiB);
        if (budget.available < critical) {
            return MemoryPressure::Critical;
        }
        if (budget.available < low) {
            return MemoryPressure::Low;
        }
    }
    return budget.stalled ? MemoryPressure::Low : MemoryPressure::Normal;
}

}
