// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <algorithm>
#include <array>
#include <atomic>
#include <cstdlib>
#include <span>
#include <utility>
#include <vector>

#include "common/alignment.h"
#include "common/common_types.h"
#include "common/logging.h"
#include "video_core/nx2_perf.h"

namespace VideoCommon {

class UsageTracker {
    static constexpr size_t BUFFER_BYTES_PER_BITSHIFT = 6;
    static constexpr size_t BUFFER_PAGE_SHIFT = 6 + BUFFER_BYTES_PER_BITSHIFT;
    static constexpr size_t BUFFER_PAGE_BYTES = 1 << BUFFER_PAGE_SHIFT;
    static constexpr size_t MaxIntervals = 32;
public:
    explicit UsageTracker(size_t size)
        : page_words{(size >> BUFFER_PAGE_SHIFT) + 1} {}

    void Reset() noexcept {
        interval_count = 0;
        bitmap_mode = false;
        pages_valid = false;
        recent.fill({~u64{0}, 0});
        recent_cursor = 0;
        touched = false;
        touched_begin = page_words;
        touched_end = 0;
        full_begin = 0;
        full_end = 0;
    }

    void Track(u64 offset, u64 size) noexcept {
        if (size == 0) {
            return;
        }
        const size_t page = offset >> BUFFER_PAGE_SHIFT;
        const size_t page_end = (offset + size) >> BUFFER_PAGE_SHIFT;
        if (page_end < page || page_end >= page_words) {
            return;
        }
        if (!bitmap_mode) {
            constexpr u64 granule = u64{1} << BUFFER_BYTES_PER_BITSHIFT;
            const u64 begin = Common::AlignDown(offset, granule);
            const u64 end = Common::AlignUp(offset + size, granule);
            if (InsertInterval(begin, end)) {
                pages_valid = false;
                return;
            }
            SwitchToBitmap();
        }
        TrackBitmap(offset, size);
    }

private:
    struct Interval {
        u64 begin;
        u64 end;
    };

    bool InsertInterval(u64 begin, u64 end) noexcept {
        size_t index = 0;
        while (index < interval_count && intervals[index].begin <= begin) {
            if (intervals[index].end >= begin) {
                begin = intervals[index].begin;
                end = (std::max)(end, intervals[index].end);
                size_t merge_end = index + 1;
                while (merge_end < interval_count && intervals[merge_end].begin <= end) {
                    end = (std::max)(end, intervals[merge_end].end);
                    ++merge_end;
                }
                const size_t moved = interval_count - merge_end;
                if (moved != 0) {
                    std::move(intervals.begin() + merge_end, intervals.begin() + interval_count,
                              intervals.begin() + index + 1);
                }
                interval_count -= merge_end - index - 1;
                intervals[index] = Interval{begin, end};
                pages_valid = false;
                return true;
            }
            ++index;
        }
        size_t merge_end = index;
        while (merge_end < interval_count && intervals[merge_end].begin <= end) {
            end = (std::max)(end, intervals[merge_end].end);
            ++merge_end;
        }
        const size_t merged = merge_end - index;
        if (interval_count - merged + 1 > MaxIntervals) {
            return false;
        }
        if (merge_end < interval_count) {
            if (merge_end == index) {
                std::move_backward(intervals.begin() + index, intervals.begin() + interval_count,
                                   intervals.begin() + interval_count + 1);
            } else if (merge_end > index + 1) {
                std::move(intervals.begin() + merge_end, intervals.begin() + interval_count,
                          intervals.begin() + index + 1);
            }
        }
        intervals[index] = Interval{begin, end};
        interval_count = interval_count - merged + 1;
        pages_valid = false;
        return true;
    }

    void EnsurePages() const noexcept {
        if (pages.size() != page_words) {
            pages.assign(page_words, 0ULL);
            pages_valid = false;
        }
    }

    void SetIntervalBits(u64 begin, u64 end) const noexcept {
        if (begin >= end || pages.empty()) {
            return;
        }
        const size_t max_bit = pages.size() * 64;
        const size_t first = static_cast<size_t>((begin >> BUFFER_BYTES_PER_BITSHIFT));
        const size_t last =
            static_cast<size_t>((std::min<u64>)(end, u64{max_bit} << BUFFER_BYTES_PER_BITSHIFT) >>
                                BUFFER_BYTES_PER_BITSHIFT);
        if (first >= last || first >= max_bit) {
            return;
        }
        const size_t clamped_last = (std::min)(last, max_bit);
        size_t bit = first;
        while (bit < clamped_last) {
            const size_t word = bit >> 6;
            const size_t offset = bit & 63;
            const size_t count = (std::min)(size_t{64} - offset, clamped_last - bit);
            const u64 mask =
                (count == 64 ? ~u64{0} : ((u64{1} << count) - 1)) << offset;
            pages[word] |= mask;
            bit += count;
        }
    }

    void SwitchToBitmap() noexcept {
        EnsurePages();
        std::fill(pages.begin(), pages.end(), 0ULL);
        for (size_t i = 0; i < interval_count; ++i) {
            SetIntervalBits(intervals[i].begin, intervals[i].end);
        }
        interval_count = 0;
        bitmap_mode = true;
        pages_valid = true;
    }

public:
    [[nodiscard]] bool IsUsed(u64 offset, u64 size) const noexcept {
        if (size == 0) {
            return false;
        }
        const size_t page = offset >> BUFFER_PAGE_SHIFT;
        const size_t page_end = (offset + size) >> BUFFER_PAGE_SHIFT;
        if (page_end < page || page_end >= page_words) {
            return false;
        }
        if (!bitmap_mode) {
            for (size_t i = 0; i < interval_count; ++i) {
                if (offset < intervals[i].end && intervals[i].begin < offset + size) {
                    return true;
                }
            }
            return false;
        }
        if (IsPageUsed(page, offset, size)) {
            return true;
        }
        if (page == page_end) {
            return false;
        }
        for (size_t i = page + 1; i < page_end; i++) {
            if (pages[i] != 0) {
                return true;
            }
        }
        const size_t offset_end = offset + size;
        const size_t offset_end_page_aligned = Common::AlignDown(offset_end, BUFFER_PAGE_BYTES);
        return offset_end > offset_end_page_aligned &&
               IsPageUsed(page_end, offset_end_page_aligned, offset_end - offset_end_page_aligned);
    }

    [[nodiscard]] std::span<const u64> Pages() const noexcept {
        if (!bitmap_mode && !pages_valid) {
            EnsurePages();
            std::fill(pages.begin(), pages.end(), 0ULL);
            for (size_t i = 0; i < interval_count; ++i) {
                SetIntervalBits(intervals[i].begin, intervals[i].end);
            }
            pages_valid = true;
        }
        EnsurePages();
        return pages;
    }

private:
    void TrackBitmap(u64 offset, u64 size) const noexcept {
        if (size == 0) {
            return;
        }
        for (const auto& [recent_offset, recent_size] : recent) {
            if (recent_offset == offset && recent_size == size) {
                return;
            }
        }
        recent[recent_cursor++ % recent.size()] = {offset, size};
        touched = true;
        const size_t page = offset >> BUFFER_PAGE_SHIFT;
        const size_t page_end = (offset + size) >> BUFFER_PAGE_SHIFT;
        if (page_end < page || page_end >= pages.size()) {
            return;
        }
        touched_begin = (std::min)(touched_begin, page);
        touched_end = (std::max)(touched_end, page_end + 1);
        TrackPage(page, offset, size);
        if (page == page_end) {
            return;
        }
        FillPages(page + 1, page_end);
        const size_t offset_end = offset + size;
        const size_t offset_end_page_aligned = Common::AlignDown(offset_end, BUFFER_PAGE_BYTES);
        if (offset_end > offset_end_page_aligned) {
            TrackPage(page_end, offset_end_page_aligned, offset_end - offset_end_page_aligned);
        }
    }

    [[nodiscard]] bool IsPageUsed(u64 page, u64 offset, u64 size) const noexcept {
        return (pages[page] & PageMask(offset, size)) != 0;
    }

    void FillPages(size_t begin, size_t end) const noexcept {
        if (begin >= end) {
            return;
        }
        if (!Nx2Perf::On(Nx2Perf::Opt::UsageTracker) || end < full_begin || begin > full_end) {
            std::fill(pages.begin() + begin, pages.begin() + end, ~u64{0});
            if (Nx2Perf::On(Nx2Perf::Opt::UsageTracker) && end - begin > full_end - full_begin) {
                full_begin = begin;
                full_end = end;
            }
            return;
        }
        if (Nx2Perf::Verify()) {
            static std::atomic<u32> logged{};
            const size_t check_begin = (std::max)(begin, full_begin);
            const size_t check_end = (std::min)(end, full_end);
            if (!std::all_of(pages.begin() + check_begin, pages.begin() + check_end,
                             [](u64 page) { return page == ~u64{0}; }) &&
                logged.fetch_add(1, std::memory_order_relaxed) < 64) {
                LOG_ERROR(HW_GPU, "Nx2Perf draw-binds: usage pages {}..{} not all tracked",
                          check_begin, check_end);
            }
            std::fill(pages.begin() + begin, pages.begin() + end, ~u64{0});
        } else {
            if (begin < full_begin) {
                std::fill(pages.begin() + begin, pages.begin() + full_begin, ~u64{0});
            }
            if (end > full_end) {
                std::fill(pages.begin() + full_end, pages.begin() + end, ~u64{0});
            }
        }
        full_begin = (std::min)(begin, full_begin);
        full_end = (std::max)(end, full_end);
    }

    [[nodiscard]] static u64 PageMask(u64 offset, u64 size) noexcept {
        if (size == 0) {
            return 0;
        }
        const size_t offset_in_page = offset % BUFFER_PAGE_BYTES;
        const size_t end_in_page = std::min<size_t>(BUFFER_PAGE_BYTES, offset_in_page + size);
        const size_t first_bit = offset_in_page >> BUFFER_BYTES_PER_BITSHIFT;
        const size_t end_bit =
            (end_in_page + (size_t{1} << BUFFER_BYTES_PER_BITSHIFT) - 1) >> BUFFER_BYTES_PER_BITSHIFT;
        const size_t num_bits = end_bit - first_bit;
        if (num_bits == 0) {
            return 0;
        }
        const u64 mask = num_bits >= 64 ? ~u64{0} : ((u64{1} << num_bits) - 1);
        return mask << first_bit;
    }

    void TrackPage(u64 page, u64 offset, u64 size) const noexcept {
        pages[page] |= PageMask(offset, size);
    }

private:
    mutable std::vector<u64> pages;
    size_t page_words{};
    std::array<Interval, MaxIntervals> intervals{};
    size_t interval_count{};
    bool bitmap_mode{};
    mutable bool pages_valid{};
    mutable std::array<std::pair<u64, u64>, 4> recent{{{~u64{0}, 0}, {~u64{0}, 0}, {~u64{0}, 0}, {~u64{0}, 0}}};
    mutable size_t recent_cursor{};
    mutable bool touched{};
    mutable size_t touched_begin{};
    mutable size_t touched_end{};
    mutable size_t full_begin{};
    mutable size_t full_end{};
};

}
