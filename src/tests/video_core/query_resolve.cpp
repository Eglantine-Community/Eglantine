// SPDX-FileCopyrightText: Copyright 2026 Lichii Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from https://github.com/zortos293/lichii/pull/2879

#include <algorithm>
#include <array>
#include <numeric>
#include <span>
#include <vector>

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>

#include "common/common_types.h"
#include "video_core/query_cache/samples_query_resolve.h"

TEST_CASE("Query resolve covers the live tail without adding a report",
          "[video_core][query_cache]") {
    struct Query {
        size_t size_slots;
    };
    constexpr std::array<u64, 6> samples{2, 3, 7, 11, 13, 17};
    const auto sum = [&](size_t count) {
        return std::accumulate(samples.begin(), samples.begin() + count, u64{0});
    };

    const size_t reported = GENERATE(size_t{1}, size_t{2}, size_t{3});
    const size_t tail = GENERATE(size_t{0}, size_t{1}, size_t{2}, size_t{3});
    const u64 stale = GENERATE(u64{0}, u64{99});
    const u64 initial = GENERATE(u64{0}, u64{17}, ~u64{0});
    const u64 next = GENERATE(u64{1}, u64{9}, u64{17}, u64{35});
    const Query report{reported};
    const Query live{reported + tail};
    constexpr std::array<size_t, 1> reports{0};
    std::array<u64, samples.size()> packed;
    packed.fill(stale);
    u64 carry = initial;
    VideoCommon::ResolveSamplesQueryRanges(
        reports, {}, &live, initial != 0, [&](size_t) -> const Query& { return report; },
        [&](std::span<const size_t> range, const Query& coverage, size_t start, bool read_carry,
            bool scan) {
            REQUIRE(range.size() == 1);
            CHECK(start == 0);
            CHECK(scan);
            std::copy_n(samples.begin(), coverage.size_slots, packed.begin() + start);
            carry = read_carry ? carry : 0;
            for (size_t slot = start; slot < start + coverage.size_slots; ++slot) {
                carry += packed[slot];
                packed[slot] = carry;
            }
        });
    CHECK(packed[reported - 1] == initial + sum(reported));
    CHECK(carry + next == initial + sum(reported + tail) + next);
}

TEST_CASE("Query resolve packs only the reported prefixes and the post-reset tail",
          "[video_core][query_cache]") {
    struct Query {
        std::span<const u64> samples;
        size_t size_slots;
    };
    constexpr std::array<u64, 3> before{1, 1, 99};
    constexpr std::array<u64, 2> after{1, 1};
    const Query report{before, 2};
    const Query live{after, 2};
    constexpr std::array<size_t, 1> reports{0};
    constexpr std::array<size_t, 1> resets{1};
    const u64 initial = GENERATE(u64{0}, u64{17}, ~u64{0});
    u64 carry = initial;
    std::vector<u64> results;
    VideoCommon::ResolveSamplesQueryRanges(
        reports, resets, &live, true, [&](size_t) -> const Query& { return report; },
        [&](std::span<const size_t> range, const Query& coverage, size_t start, bool read_carry,
            bool scan) {
            CHECK(start == results.size());
            CHECK(scan);
            CHECK(range.size() == (start == 0 ? 1 : 0));
            carry = read_carry ? carry : 0;
            for (const auto value : coverage.samples.first(coverage.size_slots)) {
                carry += value;
                results.push_back(carry);
            }
        });
    CHECK(results == std::vector<u64>{initial + 1, initial + 2, 1, 2});
    CHECK(carry + 1 == 3);
}

TEST_CASE("Query resolve keeps only the longest prefix between resets",
          "[video_core][query_cache]") {
    struct Query {
        size_t size_slots;
    };
    constexpr std::array<Query, 5> queries{{{1}, {256}, {1}, {2}, {3}}};
    constexpr std::array<size_t, 5> reports{0, 1, 2, 3, 4};
    constexpr std::array<size_t, 3> resets{2, 3, 5};
    std::vector<size_t> starts;
    std::vector<size_t> lengths;
    VideoCommon::ResolveSamplesQueryRanges<Query>(
        reports, resets, nullptr, true, [&](size_t id) -> const Query& { return queries[id]; },
        [&](std::span<const size_t> range, const Query& coverage, size_t start, bool read_carry,
            bool scan) {
            REQUIRE_FALSE(range.empty());
            CHECK(read_carry == (start == 0));
            CHECK(scan == (start != 256));
            starts.push_back(start);
            lengths.push_back(coverage.size_slots);
        });
    CHECK(starts == std::vector<size_t>{0, 256, 257});
    CHECK(lengths == std::vector<size_t>{256, 1, 3});
}
