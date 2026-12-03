// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <vector>

#include "common/common_types.h"

namespace Core::NvnHle::Hle {

/// Scheduler-lock-owned sleepers. Sequence zero also accepts generic completion notifications.
template <typename Thread>
class CompletionWaiters {
public:
    void Add(Thread* thread, u64 target) {
        waiters.push_back({thread, target});
    }

    void Remove(Thread* thread) {
        std::erase_if(waiters, [thread](const Entry& entry) { return entry.thread == thread; });
    }

    void WakeThrough(u64 completed, auto&& wake) {
        std::erase_if(waiters, [&](const Entry& entry) {
            if (entry.target > completed) {
                return false;
            }
            wake(entry.thread);
            return true;
        });
    }

    void Clear() {
        waiters.clear();
    }

private:
    struct Entry {
        Thread* thread{};
        u64 target{};
    };
    std::vector<Entry> waiters;
};

} // namespace Core::NvnHle::Hle
