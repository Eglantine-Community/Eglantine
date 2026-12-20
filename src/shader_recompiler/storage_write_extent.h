// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later
// Ported from https://github.com/zortos293/Lichii/commit/ee155a555b674592c0333f6ac9aa5bbbeba3b08f

#pragma once

#include <algorithm>
#include <array>
#include <compare>
#include <optional>

#include "common/common_types.h"

namespace Shader {

struct StorageWriteExtent {
    bool bounded{};
    bool guarded{};
    u32 const_end{};
    std::array<u32, 3> local_stride{};
    std::array<u32, 3> group_stride{};
    u32 guard_const{};
    std::array<u32, 3> guard_local_stride{};
    std::array<u32, 3> guard_group_stride{};

    auto operator<=>(const StorageWriteExtent&) const = default;
};

[[nodiscard]] constexpr std::optional<u64> ResolveStorageWriteExtent(
    const StorageWriteExtent& extent, const std::array<u32, 3>& block,
    const std::optional<std::array<u32, 3>>& grid) {
    if (!extent.bounded) {
        return std::nullopt;
    }
    const auto evaluate = [&](u64 constant, const std::array<u32, 3>& local,
                              const std::array<u32, 3>& group) -> std::optional<u64> {
        constexpr u64 limit = u64{1} << 62;
        u64 total = constant;
        for (size_t i = 0; i < 3; ++i) {
            if (block[i] == 0) {
                return std::nullopt;
            }
            const u64 local_max = u64{block[i]} - 1;
            if (local[i] != 0 && local_max != 0) {
                if (local_max > limit / local[i]) {
                    return std::nullopt;
                }
                total += u64{local[i]} * local_max;
            }
            if (group[i] == 0) {
                continue;
            }
            if (!grid || (*grid)[i] == 0) {
                return std::nullopt;
            }
            const u64 group_max = u64{(*grid)[i]} - 1;
            if (group_max != 0) {
                if (group_max > limit / group[i]) {
                    return std::nullopt;
                }
                total += u64{group[i]} * group_max;
            }
            if (total > limit) {
                return std::nullopt;
            }
        }
        return total;
    };
    if (extent.guarded) {
        const auto guard =
            evaluate(extent.guard_const, extent.guard_local_stride, extent.guard_group_stride);
        if (!guard || *guard >= 0x10000) {
            return std::nullopt;
        }
    }
    return evaluate(extent.const_end, extent.local_stride, extent.group_stride);
}

constexpr void MergeStorageWriteExtent(StorageWriteExtent& base, const StorageWriteExtent& other) {
    if (!base.bounded || !other.bounded) {
        base = StorageWriteExtent{};
        return;
    }
    const auto max3 = [](std::array<u32, 3>& lhs, const std::array<u32, 3>& rhs) {
        for (size_t i = 0; i < 3; ++i) {
            lhs[i] = (std::max)(lhs[i], rhs[i]);
        }
    };
    base.const_end = (std::max)(base.const_end, other.const_end);
    max3(base.local_stride, other.local_stride);
    max3(base.group_stride, other.group_stride);
    if (other.guarded) {
        if (base.guarded) {
            base.guard_const = (std::max)(base.guard_const, other.guard_const);
            max3(base.guard_local_stride, other.guard_local_stride);
            max3(base.guard_group_stride, other.guard_group_stride);
        } else {
            base.guarded = true;
            base.guard_const = other.guard_const;
            base.guard_local_stride = other.guard_local_stride;
            base.guard_group_stride = other.guard_group_stride;
        }
    }
}

}
