// SPDX-FileCopyrightText: Copyright 2026 Eglantine contributors
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <array>
#include <cstddef>
#include <limits>
#include <map>

#include "common/common_types.h"

namespace Vulkan::Nvn {

// Small writers share a bounded search window. Large writers have their own exact interval
// checks so a single large texture cannot expand every search of the small writers.
template <typename Writer>
class TextureWriterIndex {
public:
    static constexpr u64 SMALL_SPAN_LIMIT = 128 * 1024;

    [[nodiscard]] bool Add(u64 begin, u64 size, Writer& writer) {
        if (size == 0 || size > (std::numeric_limits<u64>::max)() - begin) {
            return false;
        }
        if (size > SMALL_SPAN_LIMIT) {
            for (std::size_t i = 0; i < large_count; ++i) {
                if (large[i].writer == &writer) {
                    return true;
                }
            }
            if (large_count == large.size()) {
                return false;
            }
            large[large_count++] = {begin, begin + size, &writer};
            return true;
        }

        const auto [first, last] = small.equal_range(begin);
        for (auto it = first; it != last; ++it) {
            if (it->second == &writer) {
                return true;
            }
        }
        if (small.size() == MAX_SMALL_WRITERS) {
            return false;
        }
        small.emplace_hint(last, begin, &writer);
        max_small_size = (std::max)(max_small_size, size);
        return true;
    }

    void Remove(u64 begin, u64 size, const Writer& writer) {
        if (size > SMALL_SPAN_LIMIT) {
            for (std::size_t i = 0; i < large_count; ++i) {
                if (large[i].writer == &writer) {
                    large[i] = large[--large_count];
                    return;
                }
            }
            return;
        }
        const auto [first, last] = small.equal_range(begin);
        for (auto it = first; it != last; ++it) {
            if (it->second == &writer) {
                small.erase(it);
                return;
            }
        }
    }

    // The visitor finishes the small-candidate overlap check and applies live image predicates.
    [[nodiscard]] bool Visit(u64 begin, u64 end, const auto& visitor) const {
        const u64 start = begin > max_small_size ? begin - max_small_size : 0;
        for (auto it = small.lower_bound(start); it != small.end() && it->first < end; ++it) {
            if (visitor(it->first, *it->second)) {
                return true;
            }
        }
        for (std::size_t i = 0; i < large_count; ++i) {
            const LargeWriter& entry = large[i];
            if (entry.begin < end && entry.end > begin && visitor(entry.begin, *entry.writer)) {
                return true;
            }
        }
        return false;
    }

private:
    struct LargeWriter {
        u64 begin{};
        u64 end{};
        Writer* writer{};
    };
    static constexpr std::size_t MAX_SMALL_WRITERS = 1024;
    std::multimap<u64, Writer*> small;
    u64 max_small_size{};
    std::array<LargeWriter, 16> large{};
    std::size_t large_count{};
};

} // namespace Vulkan::Nvn
