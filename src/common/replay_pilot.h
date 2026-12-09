// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <chrono>

#include "common/common_types.h"

namespace Common::ReplayPilot {

using Clock = std::chrono::steady_clock;
constexpr u32 NoQueue = ~u32{0};

enum class Event {
    Enqueued,
    RecordBegin,
    RecordTerminal,
    QueueAccepted,
    TerminalSubmitted,
    TerminalFailed,
    GpuObserved,
    GuestVisible,
};

enum class Metric {
    TextureStockScan,
    TextureWriterScan,
    TextureWriterEligible,
    MirrorCollect,
    MirrorDirtyRuns,
    MirrorDemandRuns,
    MirrorUnusedRearms,
    MirrorPrefetchGroups,
    MirrorPrefetchOwners,
    MirrorPrefetchSkipped,
    MirrorPrefetchCollect,
    MirrorPrefetchRecord,
    Count,
};

namespace Detail {
extern const bool enabled;
} // namespace Detail

// EDEN_NX2_NVN_REPLAY_PILOT=<path> enables a bounded CSV capture for the process.
[[nodiscard]] inline bool Enabled() {
    return Detail::enabled;
}

// The sink identity connects the renderer and its guest recorder without exposing an address.
[[nodiscard]] u64 RegisterContext(const void* sink) noexcept;
[[nodiscard]] u64 FindContext(const void* sink) noexcept;
void UnregisterContext(const void* sink) noexcept;

void RecordEvent(Event event, u64 context, u64 sequence, u64 argument = 0,
                 Clock::time_point now = Clock::now(), u32 queue = NoQueue) noexcept;
void RecordGuestWait(u64 context, u64 sequence, Clock::time_point begin, Clock::time_point end,
                     bool signaled) noexcept;
void OnPresent(u64 context, Clock::time_point now) noexcept;
void RecordMetric(Metric metric, u64 elapsed_ns, u64 items = 0) noexcept;

} // namespace Common::ReplayPilot
