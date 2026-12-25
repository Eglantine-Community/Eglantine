// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// Adapted from https://github.com/zortos293/Lichii/commit/cee208f5f928b6a6135f894b7b71e93e388d7211

#pragma once

#include <exception>
#include <span>
#include <utility>
#include <vector>

#include "common/common_types.h"

namespace VideoCommon {

[[nodiscard]] inline std::vector<u32> DirtyLayerList(std::span<const u64> dirty_layers,
                                                     u32 num_layers) {
    std::vector<u32> layers;
    for (u32 layer = 0; layer < num_layers; ++layer) {
        if (layer / 64 < dirty_layers.size() &&
            ((dirty_layers[layer / 64] >> (layer % 64)) & 1) != 0) {
            layers.push_back(layer);
        }
    }
    return layers;
}

inline void MergeDirtyLayers(std::vector<u64>& into, std::vector<u64>& words) noexcept {
    if (words.size() > into.size()) {
        std::swap(into, words);
    }
    for (size_t index = 0; index < words.size(); ++index) {
        into[index] |= words[index];
    }
}

template <typename AllDirty>
class TakenDirtyLayers {
public:
    TakenDirtyLayers(std::vector<u64>& bitmap_, AllDirty all_dirty_)
        : bitmap{bitmap_}, taken{std::exchange(bitmap_, {})}, all_dirty{std::move(all_dirty_)},
          exceptions{std::uncaught_exceptions()} {}

    ~TakenDirtyLayers() {
        if (std::uncaught_exceptions() > exceptions && !all_dirty()) {
            MergeDirtyLayers(bitmap, taken);
        }
    }

    TakenDirtyLayers(const TakenDirtyLayers&) = delete;
    TakenDirtyLayers& operator=(const TakenDirtyLayers&) = delete;

    [[nodiscard]] std::span<const u64> Words() const noexcept {
        return taken;
    }

private:
    std::vector<u64>& bitmap;
    std::vector<u64> taken;
    AllDirty all_dirty;
    int exceptions;
};

template <typename AllDirty, typename Upload>
bool UploadDirtyLayers(std::vector<u64>& bitmap, u32 num_layers, AllDirty all_dirty,
                       Upload&& upload) {
    TakenDirtyLayers written{bitmap, std::move(all_dirty)};
    const std::vector<u32> layers = DirtyLayerList(written.Words(), num_layers);
    if (layers.empty() || layers.size() == num_layers) {
        return false;
    }
    upload(std::span<const u32>{layers});
    return true;
}

}
