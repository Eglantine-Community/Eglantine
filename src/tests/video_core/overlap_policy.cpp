// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>

#include "common/common_types.h"
#include "common/literals.h"
#include "video_core/buffer_cache/overlap_policy.h"

namespace {

using namespace Common::Literals;

constexpr u64 Page = 64_KiB;
constexpr u64 Limit = 128_MiB;

}

TEST_CASE("Overlap policy cuts old large buffers sharing at most one page",
          "[video_core][overlap_policy]") {
    const DAddr old_begin = 0x1000'0000;
    const DAddr wanted_begin = old_begin + Limit - Page;
    CHECK(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit, wanted_begin,
                                             wanted_begin + 4_MiB, Page, false));
    CHECK(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit + Page, old_begin + Limit,
                                             old_begin + Limit + 4_MiB, Page, false));
    CHECK(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit, old_begin + Limit - Page / 2,
                                             old_begin + Limit + 4_MiB, Page, false));
}

TEST_CASE("Overlap policy keeps smaller, multi-page, disjoint and same-frame buffers",
          "[video_core][overlap_policy]") {
    const DAddr old_begin = 0x1000'0000;
    CHECK_FALSE(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit - 1, old_begin + Limit - Page,
                                                   old_begin + Limit + 4_MiB, Page, false));
    CHECK_FALSE(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit, old_begin + Limit - 2 * Page,
                                                   old_begin + Limit + 4_MiB, Page, false));
    CHECK_FALSE(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit, old_begin + Limit - Page,
                                                   old_begin + Limit + 4_MiB, Page, true));
    CHECK_FALSE(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit, old_begin + Limit,
                                                   old_begin + Limit + 4_MiB, Page, false));
    CHECK_FALSE(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit, old_begin,
                                                   old_begin + Limit, Page, false));
    CHECK_FALSE(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit, old_begin,
                                                   old_begin + Page, 0, false));
}

TEST_CASE("Overlap policy uses the configured caching page size",
          "[video_core][overlap_policy]") {
    const DAddr old_begin = 0x2000'0000;
    const DAddr wanted_begin = old_begin + Limit - 2 * 4_KiB;
    CHECK(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit, wanted_begin,
                                             wanted_begin + 4_MiB, 64_KiB, false));
    CHECK_FALSE(VideoCommon::ShouldCutLargeOverlap(old_begin, Limit, wanted_begin,
                                                   wanted_begin + 4_MiB, 4_KiB, false));
}
