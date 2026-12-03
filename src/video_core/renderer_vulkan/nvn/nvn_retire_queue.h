// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <functional>
#include <limits>
#include <utility>
#include <vector>

#include "common/common_types.h"

namespace Vulkan::Nvn {

/// Replay-thread retirements can arrive out of sequence. Only scan when one may be ready.
class RetireQueue {
public:
    struct Entry {
        u64 after_seq;
        std::function<void()> release;
    };

    [[nodiscard]] bool empty() const {
        return pending.empty();
    }

    void clear() {
        pending.clear();
        earliest = NEVER;
    }

    void push_back(Entry entry) {
        const u64 after_seq = entry.after_seq;
        pending.push_back(std::move(entry));
        earliest = (std::min)(earliest, after_seq);
    }

    void ReleaseCompleted(u64 done) {
        if (pending.empty() || done < earliest) {
            return;
        }
        // Borrow the prior drain's capacity. Keep the local list independent of callbacks
        // that may enqueue or drain other entries. A failed allocation leaves pending intact.
        std::vector<Entry> release;
        release.swap(scratch);
        release.reserve(pending.size());
        u64 next = NEVER;
        size_t kept = 0;
        for (size_t i = 0; i < pending.size(); ++i) {
            if (pending[i].after_seq <= done) {
                release.push_back(std::move(pending[i]));
            } else {
                next = (std::min)(next, pending[i].after_seq);
                if (kept != i) {
                    pending[kept] = std::move(pending[i]);
                }
                ++kept;
            }
        }
        pending.resize(kept);
        earliest = next;
        for (Entry& entry : release) {
            entry.release();
        }
        release.clear();
        if (release.capacity() > scratch.capacity()) {
            release.swap(scratch);
        }
    }

private:
    static constexpr u64 NEVER = std::numeric_limits<u64>::max();
    u64 earliest{NEVER};
    std::vector<Entry> pending;
    std::vector<Entry> scratch;
};

} // namespace Vulkan::Nvn
