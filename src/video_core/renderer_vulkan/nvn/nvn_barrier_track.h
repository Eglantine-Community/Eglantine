// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later


#pragma once

#include <algorithm>
#include <array>
#include <bit>
#include <cstdint>
#include <functional>
#include <iterator>
#include <span>
#include <utility>
#include <vector>

#include "common/common_types.h"
#include "video_core/vulkan_common/vulkan_wrapper.h"

namespace Vulkan::Nvn {

inline constexpr u32 BARRIER_MERGE_BUFFERS = 1;
inline constexpr u32 BARRIER_MERGE_INLINE = 2;
inline constexpr u32 BARRIER_MERGE_ADJACENT = 4;

[[nodiscard]] constexpr u32 BarrierMergeMask(u64 mode) {
    switch (mode) {
    case 0:
        return 0;
    case 2:
        return BARRIER_MERGE_BUFFERS;
    case 3:
        return BARRIER_MERGE_INLINE;
    case 4:
        return BARRIER_MERGE_ADJACENT;
    default:
        return BARRIER_MERGE_BUFFERS | BARRIER_MERGE_INLINE | BARRIER_MERGE_ADJACENT;
    }
}

struct BufferAccess {
    VkBuffer buffer{};
    u64 begin{};
    u64 end{};
    bool write{};
};

class BarrierTracker {
public:
    static constexpr size_t MAX_RANGES = 256;

    [[nodiscard]] bool Empty() const noexcept {
        return ranges.empty() && !saturated;
    }

    [[nodiscard]] bool Conflicts(std::span<const BufferAccess> accesses) const noexcept {
        if (saturated) {
            return !accesses.empty();
        }
        for (const BufferAccess& access : accesses) {
            if (access.buffer == VK_NULL_HANDLE || access.end < access.begin) {
                return true;
            }
            if (access.end == access.begin) {
                continue;
            }
            for (auto i = buckets[Bucket(access.buffer)].first; i != 0; i = next[i - 1]) {
                const BufferAccess& noted = ranges[i - 1];
                if (noted.buffer == access.buffer && noted.begin < access.end &&
                    access.begin < noted.end && (noted.write || access.write)) {
                    return true;
                }
            }
        }
        return false;
    }

    void Note(std::span<const BufferAccess> accesses) {
        for (const BufferAccess& access : accesses) {
            if (access.buffer == VK_NULL_HANDLE || access.end < access.begin) {
                saturated = true;
                continue;
            }
            if (access.end == access.begin) {
                continue;
            }
            Add(access);
        }
    }

    void Clear() noexcept {
        if (!ranges.empty()) {
            buckets.fill({});
            ranges.clear();
        }
        saturated = false;
    }

    [[nodiscard]] size_t Size() const noexcept {
        return ranges.size();
    }
    [[nodiscard]] bool Saturated() const noexcept {
        return saturated;
    }

private:
    using Index = std::uint16_t;
    struct Chain {
        Index first{};
        Index last{};
    };
    static constexpr size_t BUCKETS = 64;
    static size_t Bucket(VkBuffer buffer) noexcept {
        const u64 key = std::bit_cast<u64>(buffer);
        return ((key >> 4) ^ (key >> 10) ^ (key >> 16)) % BUCKETS;
    }

    void Add(BufferAccess access) {
        if (saturated) {
            return;
        }
        auto& chain = buckets[Bucket(access.buffer)];
        for (auto i = chain.first; i != 0; i = next[i - 1]) {
            BufferAccess& noted = ranges[i - 1];
            if (noted.buffer == access.buffer && noted.write == access.write &&
                noted.begin <= access.end && access.begin <= noted.end) {
                noted.begin = (std::min)(noted.begin, access.begin);
                noted.end = (std::max)(noted.end, access.end);
                return;
            }
        }
        if (ranges.size() >= MAX_RANGES) {
            saturated = true;
            return;
        }
        ranges.push_back(access);
        const auto index = static_cast<Index>(ranges.size());
        if (chain.first == 0) {
            chain.first = index;
        } else {
            next[chain.last - 1] = index;
        }
        chain.last = index;
        next[index - 1] = 0;
    }

    std::array<Chain, BUCKETS> buckets{};
    std::array<Index, MAX_RANGES> next{};
    std::vector<BufferAccess> ranges;
    bool saturated{false};
};

class PassReadTracker {
public:
    static constexpr u64 WHOLE = ~u64{0};
    static constexpr size_t MAX_DEFERRED = 16384;

    explicit PassReadTracker(bool defer_ = true) : defer{defer_} {}

    void NoteRead(const void* resource, u64 begin, u64 end) {
        if (begin >= end || CoversAllReads()) {
            return;
        }
        const Range read{resource, begin, end};
        if (!defer) {
            if (ranges.size() == ordered || !ranges.back().TryJoin(read)) {
                Append(read);
            }
            return;
        }
        const size_t bucket = Bucket(resource);
        const u64 bit = u64{1} << bucket;
        Range& slot = slots[bucket];
        if ((occupied & bit) != 0) {
            if (slot.TryJoin(read)) {
                return;
            }
            Append(slot);
        }
        occupied |= bit;
        slot = read;
    }

    [[nodiscard]] bool CoversAllReads() const noexcept {
        return unknown_recent || unknown_ordered;
    }

    void NoteUnknownRead() noexcept {
        unknown_recent = true;
    }

    void OnBarrier() {
        for (; occupied != 0; occupied &= occupied - 1) {
            Append(slots[std::countr_zero(occupied)]);
        }
        if (ordered != ranges.size()) {
            ordered = ranges.size();
            indexed = false;
            queried = false;
        }
        unknown_ordered = CoversAllReads();
        unknown_recent = false;
    }

    [[nodiscard]] bool AnyOrdered() const noexcept {
        return ordered != 0 || unknown_ordered;
    }

    [[nodiscard]] bool AnyConflict(const void* resource, u64 begin, u64 end) const noexcept {
        if (begin >= end) {
            return false;
        }
        if (CoversAllReads()) {
            return true;
        }
        const auto overlaps = [&](const Range& range) {
            return range.resource == resource && range.begin < end && begin < range.end;
        };
        if (std::ranges::any_of(ranges, overlaps)) {
            return true;
        }
        for (u64 bits = occupied; bits != 0; bits &= bits - 1) {
            if (overlaps(slots[std::countr_zero(bits)])) {
                return true;
            }
        }
        return false;
    }

    [[nodiscard]] bool WriteConflicts(const void* resource, u64 begin, u64 end) {
        if (!AnyOrdered() || begin >= end) {
            return false;
        }
        if (unknown_ordered) {
            return true;
        }
        const auto overlaps = [&](const Range& range) {
            return range.resource == resource && range.begin < end && begin < range.end;
        };
        if (ordered <= 32 || !queried) {
            queried = true;
            return std::ranges::any_of(std::span{ranges}.first(ordered), overlaps);
        }
        if (!indexed) {
            IndexOrdered();
        }
        const auto reads = std::span{ranges}.first(ordered);
        const auto it = std::ranges::lower_bound(reads, Range{resource, end, end}, Range::Before);
        return it != reads.begin() && overlaps(*std::prev(it));
    }

    void Clear() noexcept {
        ranges.clear();
        occupied = 0;
        ordered = 0;
        unknown_recent = false;
        unknown_ordered = false;
        indexed = false;
        queried = false;
    }

private:
    struct Range {
        const void* resource{};
        u64 begin{};
        u64 end{};

        static bool Before(const Range& a, const Range& b) noexcept {
            return a.resource == b.resource ? a.begin < b.begin
                                            : std::less<const void*>{}(a.resource, b.resource);
        }

        bool TryJoin(const Range& other) noexcept {
            if (resource != other.resource || end < other.begin || other.end < begin) {
                return false;
            }
            begin = (std::min)(begin, other.begin);
            end = (std::max)(end, other.end);
            return true;
        }
    };

    void Append(const Range& range) {
        if (ranges.size() == MAX_DEFERRED) {
            unknown_recent = true;
        } else {
            ranges.push_back(range);
        }
    }

    void IndexOrdered() {
        const auto reads = std::span{ranges}.first(ordered);
        std::ranges::sort(reads, Range::Before);
        size_t kept = 1;
        for (const Range& read : reads.subspan(1)) {
            if (!reads[kept - 1].TryJoin(read)) {
                reads[kept++] = read;
            }
        }
        ranges.erase(ranges.begin() + kept, ranges.begin() + ordered);
        ordered = kept;
        indexed = true;
    }

    static constexpr size_t BUCKETS = 64;
    static size_t Bucket(const void* resource) noexcept {
        const auto key = reinterpret_cast<std::uintptr_t>(resource);
        return ((key >> 4) ^ (key >> 12)) % BUCKETS;
    }

    static_assert(BUCKETS == 64);

    std::array<Range, BUCKETS> slots{};
    u64 occupied{};
    std::vector<Range> ranges;
    size_t ordered{};
    bool defer{true};
    bool unknown_recent{};
    bool unknown_ordered{};
    bool indexed{};
    bool queried{};
};

}
