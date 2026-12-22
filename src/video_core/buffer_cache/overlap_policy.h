// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>

#include "common/common_types.h"
#include "common/literals.h"

namespace VideoCommon {

[[nodiscard]] inline bool ShouldCutLargeOverlap(DAddr overlap_begin, u64 overlap_size,
                                                 DAddr wanted_begin, DAddr wanted_end,
                                                 u64 caching_page_size, bool created_this_frame) {
    using namespace Common::Literals;
    static constexpr u64 CHAIN_LIMIT = 128_MiB;
    if (created_this_frame || overlap_size < CHAIN_LIMIT || caching_page_size == 0) {
        return false;
    }
    const DAddr shared_begin = (std::max)(overlap_begin, wanted_begin);
    const DAddr shared_end = (std::min)(overlap_begin + overlap_size, wanted_end);
    return shared_end > shared_begin && shared_end - shared_begin <= caching_page_size;
}

}
