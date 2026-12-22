// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2025 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2021 yuzu Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <limits>
#include <utility>

#include "common/scope_exit.h"
#include "video_core/host1x/syncpoint_manager.h"

namespace Tegra {

namespace Host1x {

SyncpointManager::ActionHandle SyncpointManager::RegisterAction(
    std::atomic<u32>& syncpoint, std::list<RegisteredAction>& action_storage, u32 expected_value,
    std::function<void()>&& action) {
    if (syncpoint.load(std::memory_order_acquire) >= expected_value) {
        action();
        return {};
    }

    {
        std::scoped_lock lk(guard);
        if (syncpoint.load(std::memory_order_relaxed) < expected_value) {
            auto it = action_storage.begin();
            while (it != action_storage.end()) {
                if (it->expected_value >= expected_value) {
                    break;
                }
                ++it;
            }
            const ActionHandle id = ++last_action_id;
            action_storage.emplace(it, expected_value, id, std::move(action));
            return id;
        }
    }
    action();
    return {};
}

void SyncpointManager::DeregisterAction(std::list<RegisteredAction>& action_storage,
                                        const ActionHandle& handle) {
    if (handle == 0) {
        return;
    }
    const auto matches = [&handle](const RegisteredAction& action) {
        return action.id == handle;
    };
    std::unique_lock lk(guard);
    if (const auto it = std::ranges::find_if(action_storage, matches);
        it != action_storage.end()) {
        action_storage.erase(it);
        return;
    }
    while (true) {
        const DueActions* running_in{};
        for (DueActions& due : due_actions) {
            if (const auto it = std::ranges::find_if(due.pending, matches);
                it != due.pending.end()) {
                due.pending.erase(it);
                return;
            }
            if (due.running == handle) {
                running_in = &due;
            }
        }
        if (running_in == nullptr || running_in->thread == std::this_thread::get_id()) {
            return;
        }
        action_done_cv.wait(lk);
    }
}

void SyncpointManager::DeregisterGuestAction(u32 syncpoint_id, const ActionHandle& handle) {
    DeregisterAction(guest_action_storage[syncpoint_id], handle);
}

void SyncpointManager::DeregisterHostAction(u32 syncpoint_id, const ActionHandle& handle) {
    DeregisterAction(host_action_storage[syncpoint_id], handle);
}

void SyncpointManager::IncrementGuest(u32 syncpoint_id) {
    Increment(syncpoints_guest[syncpoint_id], wait_guest_cv, guest_action_storage[syncpoint_id],
              syncpoint_id);
}

void SyncpointManager::SetGuestMirror(GuestMirror mirror) {
    std::scoped_lock lk(guard);
    guest_mirror = std::move(mirror);
}

void SyncpointManager::SetGuestValueForSaveState(u32 syncpoint_id, u32 value) {
    std::scoped_lock lk(guard);
    if (guest_mirror) {
        guest_mirror(syncpoint_id, value);
    }
    syncpoints_guest[syncpoint_id].store(value, std::memory_order_release);
}

void SyncpointManager::RewindForSaveState(u32 syncpoint_id, u32 guest_value, u32 host_value) {
    std::scoped_lock lk(guard);
    const auto rewind = [](std::atomic<u32>& syncpoint, std::list<RegisteredAction>& actions,
                           u32 value) {
        const u32 back = syncpoint.load(std::memory_order_relaxed) - value;
        for (auto& action : actions) {
            action.expected_value -= back;
        }
        syncpoint.store(value, std::memory_order_release);
    };
    if (guest_mirror) {
        guest_mirror(syncpoint_id, guest_value);
    }
    rewind(syncpoints_guest[syncpoint_id], guest_action_storage[syncpoint_id], guest_value);
    rewind(syncpoints_host[syncpoint_id], host_action_storage[syncpoint_id], host_value);
}

bool SyncpointManager::HasPendingHostActions(u32 syncpoint_id) const {
    std::scoped_lock lk(guard);
    return !host_action_storage[syncpoint_id].empty();
}

void SyncpointManager::AdvanceForSaveState(u32 syncpoint_id, u32 guest_value, u32 host_value) {
    std::scoped_lock lk(guard);
    const auto run_due = [](std::list<RegisteredAction>& actions, u32 value) {
        auto it = actions.begin();
        while (it != actions.end() && it->expected_value <= value) {
            it->action();
            it = actions.erase(it);
        }
    };
    const auto advance = [&](std::atomic<u32>& syncpoint, std::condition_variable& wait_cv,
                             std::list<RegisteredAction>& actions, u32 value,
                             std::optional<u32> mirrored_id) {
        const u32 from = syncpoint.load(std::memory_order_relaxed);
        if (from == value) {
            return;
        }
        if (value < from) {
            constexpr u32 PreWrap = std::numeric_limits<u32>::max();
            if (mirrored_id && guest_mirror) {
                guest_mirror(*mirrored_id, PreWrap);
            }
            syncpoint.store(PreWrap, std::memory_order_release);
            run_due(actions, PreWrap);
        }
        if (mirrored_id && guest_mirror) {
            guest_mirror(*mirrored_id, value);
        }
        syncpoint.store(value, std::memory_order_release);
        run_due(actions, value);
        wait_cv.notify_all();
    };
    advance(syncpoints_guest[syncpoint_id], wait_guest_cv, guest_action_storage[syncpoint_id],
            guest_value, syncpoint_id);
    advance(syncpoints_host[syncpoint_id], wait_host_cv, host_action_storage[syncpoint_id],
            host_value, std::nullopt);
}

void SyncpointManager::IncrementHost(u32 syncpoint_id) {
    Increment(syncpoints_host[syncpoint_id], wait_host_cv, host_action_storage[syncpoint_id]);
}

void SyncpointManager::WaitGuest(u32 syncpoint_id, u32 expected_value) {
    Wait(syncpoints_guest[syncpoint_id], wait_guest_cv, expected_value);
}

void SyncpointManager::WaitHost(u32 syncpoint_id, u32 expected_value) {
    Wait(syncpoints_host[syncpoint_id], wait_host_cv, expected_value);
}

void SyncpointManager::Increment(std::atomic<u32>& syncpoint, std::condition_variable& wait_cv,
                                 std::list<RegisteredAction>& action_storage,
                                 std::optional<u32> mirrored_id) {
    std::unique_lock lk(guard);
    std::optional<DueActions> due;
    if (!action_storage.empty() &&
        action_storage.front().expected_value <= syncpoint.load(std::memory_order_relaxed) + 1) {
        due.emplace();
    }
    if (mirrored_id && guest_mirror) {
        guest_mirror(*mirrored_id, syncpoint.load(std::memory_order_relaxed) + 1);
    }
    const u32 new_value{syncpoint.fetch_add(1, std::memory_order_acq_rel) + 1};
    wait_cv.notify_all();
    if (!due) {
        return;
    }
    auto end = action_storage.begin();
    while (end != action_storage.end() && end->expected_value <= new_value) {
        ++end;
    }
    due->pending.splice(due->pending.end(), action_storage, action_storage.begin(), end);
    due_actions.push_back(*due);
    SCOPE_EXIT {
        const bool was_unlocked = !lk.owns_lock();
        if (was_unlocked) {
            lk.lock();
        }
        due_actions.erase(due_actions.iterator_to(*due));
        if (was_unlocked) {
            action_done_cv.notify_all();
            lk.unlock();
        }
    };
    while (!due->pending.empty()) {
        std::function<void()> action{std::move(due->pending.front().action)};
        due->running = due->pending.front().id;
        due->pending.pop_front();
        lk.unlock();
        action();
        action = nullptr;
        lk.lock();
        due->running = 0;
        action_done_cv.notify_all();
    }
}

void SyncpointManager::Wait(std::atomic<u32>& syncpoint, std::condition_variable& wait_cv,
                            u32 expected_value) {
    const auto pred = [&]() { return syncpoint.load(std::memory_order_acquire) >= expected_value; };
    if (pred()) {
        return;
    }

    std::unique_lock lk(guard);
    wait_cv.wait(lk, pred);
}

}

}
