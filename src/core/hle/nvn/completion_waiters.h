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
    void Add(Thread* thread, u64 target, bool queue_finish = false) {
        waiters.push_back({thread, target, queue_finish});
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

    void WakeQueueFinish(u64 target, auto&& wake) {
        std::erase_if(waiters, [&](const Entry& entry) {
            if (!entry.queue_finish || entry.target != target) {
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
        bool queue_finish{};
    };
    std::vector<Entry> waiters;
};

} // namespace Core::NvnHle::Hle
