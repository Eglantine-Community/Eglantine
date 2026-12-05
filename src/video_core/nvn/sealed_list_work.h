// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <atomic>
#include <memory>
#include <span>
#include <vector>

#include "common/common_types.h"
#include "video_core/nvn/sink.h"

namespace VideoCommon::Nvn {

struct SealedTransfer {
    u64 dst;
    u64 size;
    u64 src; ///< zero for fills (otherwise a nonzero guest address)
    u32 value;
};

struct SealedTransferRun {
    u32 begin, end; ///< offsets of the original records, in words
    u32 first, count; ///< slice of PreparedSealedList::transfers
    u64 low, high; ///< one direct pool must cover all of these addresses
};

struct PreparedSealedList {
    std::vector<UniformSnapshot::Range> uniform_ranges;
    u64 uniform_bindings{};
    std::vector<SealedTransfer> transfers;
    std::vector<SealedTransferRun> transfer_runs;
};

/// Single publication. Readers retain the state and never wait for the worker.
class SealedListWork {
public:
    [[nodiscard]] const PreparedSealedList* Ready() const noexcept {
        return ready.load(std::memory_order_acquire);
    }

    void Prepare(std::span<const u64> words);

private:
    PreparedSealedList work;
    std::atomic<const PreparedSealedList*> ready{};
};

inline constexpr size_t MIN_SEALED_WORK_WORDS = 256;
inline constexpr size_t MAX_SEALED_WORK_WORDS = 32u << 10;
inline constexpr u32 MIN_SEALED_TRANSFERS = 8;
inline constexpr u32 MAX_SEALED_TRANSFERS = 64;

[[nodiscard]] bool SealedListWorkEnabled() noexcept;
void StartSealedListWorker() noexcept;

/// Returns an empty handle if the bounded worker is busy. This aliases only immutable words,
/// never a guest handle or a buffer resolved against the live renderer state.
[[nodiscard]] std::shared_ptr<SealedListWork> ScheduleSealedListWork(
    const std::shared_ptr<const std::vector<u64>>& words) noexcept;

} // namespace VideoCommon::Nvn
