// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <functional>
#include <numeric>
#include <span>
#include <vector>

#include "common/common_types.h"

namespace Vulkan::Nvn {

template <typename Target>
[[nodiscard]] bool InlineWritesOverlap(const Target& a, const Target& b) {
    return a.buffer == b.buffer && a.offset < b.offset + b.range && b.offset < a.offset + a.range;
}

/// Scratch for finding copies wholly covered by a single later write to the same buffer.
class InlineWriteCoverage {
public:
    template <typename Target>
    [[nodiscard]] bool Prepare(std::span<const Target> targets) {
        if (targets.size() < 64) {
            return false;
        }

        const Target& first = targets.front();
        const Target& last = targets.back();
        all_identical = false;
        if (first.buffer == last.buffer && first.offset == last.offset && first.range == last.range) {
            all_identical = std::ranges::all_of(targets.subspan(1, targets.size() - 2),
                                               [&](const Target& target) {
                return target.buffer == first.buffer && target.offset == first.offset &&
                       target.range == first.range;
            });
            if (all_identical) {
                return true;
            }
        }

        bool ascending = true;
        bool descending = true;
        for (size_t i = 1; i < targets.size(); ++i) {
            if (targets[i].buffer != targets.front().buffer) {
                ascending = descending = false;
                break;
            }
            ascending &= targets[i - 1].offset <= targets[i].offset;
            descending &= targets[i - 1].offset >= targets[i].offset;
            if (!ascending && !descending) {
                break;
            }
        }
        if (ascending || descending) {
            covered.resize(targets.size());
            covered.back() = false;
            u64 greatest_end = targets.back().offset + targets.back().range;
            for (size_t i = targets.size() - 1; i-- != 0;) {
                const u64 end = targets[i].offset + targets[i].range;
                // With ascending offsets, only the equal-start run can cover this write.
                if (!descending && targets[i].offset != targets[i + 1].offset) {
                    covered[i] = false;
                    greatest_end = end;
                } else {
                    covered[i] = end <= greatest_end;
                    greatest_end = (std::max)(greatest_end, end);
                }
            }
            return true;
        }
        if (targets.size() < 256 || targets.size() > 65536) {
            return false;
        }

        PrepareFenwick(targets);
        return true;
    }

    template <typename Target>
    [[nodiscard]] bool Superseded(std::span<const Target> targets, size_t i, bool prepared) const {
        if (prepared) {
            return all_identical ? i + 1 < targets.size() : covered[i] != 0;
        }
        const Target& target = targets[i];
        return std::ranges::any_of(targets.subspan(i + 1), [&](const Target& later) {
            return later.buffer == target.buffer && later.offset <= target.offset &&
                   target.offset + target.range <= later.offset + later.range;
        });
    }

private:
    struct Group {
        u32 base;
        u32 count;
        u32 first_written{};
    };

    struct Rank {
        u32 group;
        u32 start;
    };

    template <typename Target>
    void PrepareFenwick(std::span<const Target> targets) {
        covered.resize(targets.size());
        sorted.resize(targets.size());
        ranks.resize(targets.size());
        groups.clear();
        std::iota(sorted.begin(), sorted.end(), u32{0});
        std::ranges::sort(sorted, [&](u32 a, u32 b) {
            const Target& lhs = targets[a];
            const Target& rhs = targets[b];
            if (lhs.buffer != rhs.buffer) {
                return std::less{}(lhs.buffer, rhs.buffer);
            }
            return lhs.offset < rhs.offset;
        });
        u32 starts = 0;
        for (size_t i = 0; i < sorted.size(); ++i) {
            const Target& current = targets[sorted[i]];
            if (i == 0 || current.buffer != targets[sorted[i - 1]].buffer) {
                groups.push_back({starts, 0});
            }
            Group& group = groups.back();
            if (group.count == 0 || current.offset != targets[sorted[i - 1]].offset) {
                ++group.count;
                ++starts;
            }
            ranks[sorted[i]] = {static_cast<u32>(groups.size() - 1), group.count};
        }
        prefix_max.assign(starts, 0);
        for (size_t i = targets.size(); i-- != 0;) {
            const Rank rank = ranks[i];
            Group& group = groups[rank.group];
            const u64 end = targets[i].offset + targets[i].range;
            // Query the inclusive prefix before inserting this write. A wrapped end can be zero,
            // so distinguish an empty prefix from one containing writes whose greatest end is zero.
            u64 greatest_end = 0;
            for (u32 j = rank.start; j != 0; j &= j - 1) {
                greatest_end = (std::max)(greatest_end, prefix_max[group.base + j - 1]);
            }
            covered[i] = group.first_written != 0 && group.first_written <= rank.start &&
                         end <= greatest_end;
            for (u32 j = rank.start; j <= group.count; j += j & (0u - j)) {
                u64& maximum = prefix_max[group.base + j - 1];
                maximum = (std::max)(maximum, end);
            }
            if (group.first_written == 0 || rank.start < group.first_written) {
                group.first_written = rank.start;
            }
        }
    }

    bool all_identical{};
    std::vector<u8> covered;
    std::vector<u32> sorted;
    std::vector<Rank> ranks;
    std::vector<Group> groups;
    std::vector<u64> prefix_max;
};

} // namespace Vulkan::Nvn
