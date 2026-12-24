// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <mutex>

#include "common/zbic_compression.h"

extern "C" int xspe_codecs_zbic_run(u8* dst, size_t dst_size, const u8* src, size_t src_size);

namespace Common::Compression {

int DecompressDataZBIC(std::span<u8> dst, std::span<const u8> src) {
    if (dst.empty() || src.empty()) {
        return -1;
    }
    static std::mutex decoder_mutex;
    const std::scoped_lock lock{decoder_mutex};
    return xspe_codecs_zbic_run(dst.data(), dst.size(), src.data(), src.size());
}

}
