// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// Adapted from https://github.com/zortos293/Lichii/commit/9928505f992001ae272d508a6afa9b25cd089d73

#pragma once

#include "common/common_types.h"
#include "video_core/surface.h"
#include "video_core/texture_cache/image_base.h"
#include "video_core/texture_cache/util.h"

namespace VideoCommon {

inline constexpr u32 LayerUploadMinSize = 64U << 20;
inline constexpr u32 PlainArrayUploadMinSize = 32U << 20;

[[nodiscard]] inline bool UploadsImageByLayer(const ImageBase& image) noexcept {
    if (True(image.flags & ImageFlagBits::SparseLayers)) {
        return true;
    }
    if (image.info.type != ImageType::e2D || image.info.resources.layers <= 1 ||
        True(image.flags & (ImageFlagBits::Unbacked | ImageFlagBits::Sparse |
                            ImageFlagBits::Remapped))) {
        return false;
    }
    if (True(image.flags & ImageFlagBits::AcceleratedUpload)) {
        return image.guest_size_bytes >= LayerUploadMinSize;
    }
    constexpr ImageFlagBits excluded = ImageFlagBits::Converted | ImageFlagBits::TrimmedLevels |
                                       ImageFlagBits::AsynchronousDecode |
                                       ImageFlagBits::Rescaled;
    return image.guest_size_bytes >= PlainArrayUploadMinSize && False(image.flags & excluded) &&
           !image.info.is_sparse && image.info.num_samples == 1 && image.info.size.depth == 1 &&
           VideoCore::Surface::GetFormatType(image.info.format) ==
               VideoCore::Surface::SurfaceType::ColorTexture &&
           image.info.layer_stride == CalculateLayerStride(image.info);
}

}
