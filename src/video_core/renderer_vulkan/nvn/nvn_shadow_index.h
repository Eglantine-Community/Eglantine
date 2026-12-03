// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <bit>
#include <cstddef>
#include <cstdint>

namespace Vulkan::Nvn {

/// Bucket indices by pool; exact comparisons and first-match order belong to the caller.
class ShadowPoolIndex {
public:
    static constexpr size_t capacity = 128;

    void Invalidate() {
        indexed_size = 0;
    }

    template <typename List, typename Match>
    [[nodiscard]] size_t Find(const List& entries, const void* pool, Match match) const {
        const size_t size = entries.size();
        const auto linear = [&] {
            for (size_t i = 0; i < size; ++i) {
                if (match(i)) {
                    return i;
                }
            }
            return size;
        };
        if (size < 24 || size > capacity) {
            return linear();
        }
        if (indexed_size != size) {
            // Erase and clear invalidate; append leaves all earlier indices intact.
            if (indexed_size == 0 || indexed_size > size) {
                buckets = {};
                indexed_size = 0;
            }
            for (size_t i = indexed_size; i < size; ++i) {
                auto& bucket = buckets[Bucket(entries[i].pool)];
                bucket.words[i / 64] |= uint64_t{1} << (i % 64);
                ++bucket.count;
            }
            indexed_size = size;
        }
        const auto& bucket = buckets[Bucket(pool)];
        if (bucket.count > size / 2) {
            return linear();
        }
        const auto& words = bucket.words;
        for (size_t word = 0; word < words.size(); ++word) {
            for (uint64_t bits = words[word]; bits != 0; bits &= bits - 1) {
                const size_t i = word * 64 + static_cast<size_t>(std::countr_zero(bits));
                if (match(i)) {
                    return i;
                }
            }
        }
        return size;
    }

private:
    static size_t Bucket(const void* pool) {
        const uint64_t aligned = reinterpret_cast<uintptr_t>(pool) >> 3;
        return static_cast<size_t>((aligned * UINT64_C(0x9e3779b97f4a7c15)) >> 59);
    }

    struct BucketState {
        std::array<uint64_t, capacity / 64> words{};
        size_t count{};
    };

    mutable std::array<BucketState, 32> buckets{};
    mutable size_t indexed_size{};
};

} // namespace Vulkan::Nvn
