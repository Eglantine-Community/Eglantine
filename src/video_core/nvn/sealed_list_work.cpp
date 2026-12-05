// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <array>
#include <cstdlib>
#include <limits>
#include <string_view>
#include <utility>

#include "common/thread_worker.h"
#include "video_core/nvn/record.h"
#include "video_core/nvn/sealed_list_work.h"
#include "video_core/nvn/uniform_snapshot.h"

namespace VideoCommon::Nvn {
namespace {

Common::ThreadWorker& SealedWorker() {
    static Common::ThreadWorker worker{1, "NVNSealedList", {},
                                       Common::ThreadPlacement::Background};
    return worker;
}

// A separate cache budget keeps speculation from evicting guest command handles.
std::atomic<size_t> sealed_bytes{};
constexpr size_t MAX_SEALED_BYTES = 8u << 20;

struct SealedReservation {
    explicit SealedReservation(size_t bytes_) : bytes{bytes_} {}
    SealedReservation(SealedReservation&& other) noexcept
        : bytes{std::exchange(other.bytes, 0)} {}
    ~SealedReservation() {
        if (bytes != 0) {
            sealed_bytes.fetch_sub(bytes, std::memory_order_relaxed);
        }
    }
    size_t bytes;
};

struct BudgetedSealedListWork final : SealedListWork {
    explicit BudgetedSealedListWork(SealedReservation reservation_)
        : reservation{std::move(reservation_)} {}
    SealedReservation reservation;
};

bool TransferRange(u64 address, u64 size) {
    return address != 0 && size != 0 && (address | size) % 4 == 0 &&
           size <= std::numeric_limits<u64>::max() - address;
}

std::optional<SealedTransfer> DecodeTransfer(const RecordHeader& header) {
    if (header.flags != 0) {
        return std::nullopt;
    }
    if (RecordOp(&header) == Op::ClearBuffer &&
        RecordPayloadSize(&header) == sizeof(ClearBufferPayload)) {
        const auto& p = *RecordPayload<ClearBufferPayload>(&header);
        if (TransferRange(p.address, p.size)) {
            return SealedTransfer{p.address, p.size, 0, p.value};
        }
    }
    if (RecordOp(&header) == Op::CopyBufferToBuffer &&
        RecordPayloadSize(&header) == sizeof(CopyBufferToBufferPayload)) {
        const auto& p = *RecordPayload<CopyBufferToBufferPayload>(&header);
        if (TransferRange(p.src, p.size) && TransferRange(p.dst, p.size)) {
            return SealedTransfer{p.dst, p.size, p.src, 0};
        }
    }
    return std::nullopt;
}

} // namespace

void SealedListWork::Prepare(std::span<const u64> words) {
    RecordReader reader{words.data(), words.size()};
    u32 offset = 0;
    u32 transfer_start = 0;
    u32 transfer_first = 0;
    const auto finish_transfers = [&] {
        const auto count = static_cast<u32>(work.transfers.size()) - transfer_first;
        if (count >= MIN_SEALED_TRANSFERS) {
            // Physical offsets preserve this disjointness when the ordered lane proves
            // every address belongs to the same contiguous, directly backed pool.
            std::array<std::pair<u64, u64>, MAX_SEALED_TRANSFERS * 2> intervals;
            size_t used = 0;
            for (const auto& transfer : std::span{work.transfers}.subspan(transfer_first, count)) {
                intervals[used++] = {transfer.dst, transfer.dst + transfer.size};
                if (transfer.src != 0) {
                    intervals[used++] = {transfer.src, transfer.src + transfer.size};
                }
            }
            const auto ranges = std::span{intervals}.first(used);
            std::ranges::sort(ranges);
            if (std::adjacent_find(ranges.begin(), ranges.end(),
                                   [](const auto& a, const auto& b) {
                                       return a.second > b.first;
                                   }) == ranges.end()) {
                work.transfer_runs.push_back({transfer_start, offset, transfer_first, count,
                                              ranges.front().first, ranges.back().second});
                transfer_first += count;
                return;
            }
        }
        work.transfers.resize(transfer_first);
    };
    while (const auto* const header = reader.Next()) {
        const u32 next = static_cast<u32>(reader.Cursor() - words.data());
        if (const auto transfer = DecodeTransfer(*header)) {
            if (work.transfers.size() == transfer_first) {
                transfer_start = offset;
            }
            work.transfers.push_back(*transfer);
            offset = next;
            if (work.transfers.size() - transfer_first == MAX_SEALED_TRANSFERS) {
                finish_transfers();
            }
            continue;
        }
        finish_transfers();
        if (RecordOp(header) == Op::BindUniformBuffers &&
            RecordPayloadSize(header) >= sizeof(BindBuffersPayload)) {
            const auto* const payload = RecordPayload<BindBuffersPayload>(header);
            const auto available = static_cast<u32>(
                (RecordPayloadSize(header) - sizeof(BindBuffersPayload)) / sizeof(BufferRange));
            const auto count = (std::min)(payload->count, available);
            work.uniform_bindings += count;
            for (const BufferRange& range :
                 std::span{TrailingArray<BufferRange>(payload), count}) {
                const auto size = (std::min)(range.size, UNIFORM_SNAPSHOT_MAX_BINDING);
                if (range.address != 0 && size != 0) {
                    work.uniform_ranges.push_back({range.address, range.address + size, 0});
                }
            }
        }
        offset = next;
    }
    finish_transfers();
    ready.store(&work, std::memory_order_release);
}

bool SealedListWorkEnabled() noexcept {
    static const bool enabled = [] {
        const char* value = std::getenv("EDEN_NX2_NVN_SEALED_LIST_WORK");
        return value == nullptr || std::string_view{value} != "0";
    }();
    return enabled;
}

void StartSealedListWorker() noexcept {
    try {
        if (SealedListWorkEnabled()) {
            (void)SealedWorker();
        }
    } catch (...) {
    }
}

std::shared_ptr<SealedListWork> ScheduleSealedListWork(
    const std::shared_ptr<const std::vector<u64>>& words) noexcept {
    if (!words || words->size() < MIN_SEALED_WORK_WORDS || words->size() > MAX_SEALED_WORK_WORDS) {
        return nullptr;
    }
    const size_t bytes = 256 + 2 * words->size() * sizeof(u64);
    size_t used = sealed_bytes.load(std::memory_order_relaxed);
    if (used > MAX_SEALED_BYTES - bytes ||
        !sealed_bytes.compare_exchange_strong(used, used + bytes, std::memory_order_relaxed)) {
        return nullptr;
    }
    SealedReservation reservation{bytes};
    try {
        auto state = std::make_shared<BudgetedSealedListWork>(std::move(reservation));
        const bool queued = SealedWorker().TryQueueWork(
            [input = std::weak_ptr{words}, result = std::weak_ptr{state}] {
                if (const auto work = result.lock()) {
                    if (const auto list = input.lock()) {
                        try {
                            work->Prepare(*list);
                        } catch (...) {
                            // A failed preparation leaves the ordinary replay path available.
                        }
                    }
                }
            },
            8);
        return queued ? std::move(state) : nullptr;
    } catch (...) {
        return nullptr;
    }
}

} // namespace VideoCommon::Nvn
