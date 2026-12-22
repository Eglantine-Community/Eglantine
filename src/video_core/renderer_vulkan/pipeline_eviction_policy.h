// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-License-Identifier: GPL-3.0-or-later

// Ported from https://github.com/zortos293/Lichii/commit/e63d0a04df

#pragma once

#include <algorithm>
#include <cstddef>
#include <numeric>
#include <span>
#include <vector>

#include "common/common_types.h"

namespace Vulkan {

inline constexpr size_t DefaultKeptPipelines = 4096;
inline constexpr u64 PipelineBytes = 300 * 1024;

constexpr size_t KeptPipelinesForMemory(u64 total_memory) {
    if (total_memory == 0) {
        return DefaultKeptPipelines;
    }
    return static_cast<size_t>(total_memory / 4 / PipelineBytes);
}

inline std::vector<size_t> PipelinesToEvict(std::span<const u64> last_uses, size_t built,
                                            size_t kept) {
    if (built <= kept) {
        return {};
    }
    std::vector<size_t> order(last_uses.size());
    std::iota(order.begin(), order.end(), size_t{0});
    std::ranges::stable_sort(order, [&](size_t a, size_t b) { return last_uses[a] < last_uses[b]; });
    order.resize(std::min(built - kept, order.size()));
    return order;
}

}
