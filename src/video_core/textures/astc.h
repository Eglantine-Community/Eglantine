// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <cstdint>
#include <optional>
#include <span>

namespace Tegra::Texture::ASTC {

enum class DecodeExecution : uint8_t { Workers, Inline };

void Decompress(std::span<const uint8_t> data, uint32_t width, uint32_t height, uint32_t depth,
                uint32_t block_width, uint32_t block_height, std::span<uint8_t> output,
                DecodeExecution execution = DecodeExecution::Workers);

/// A checked native tiled level. Disjoint block-row ranges can decode concurrently.
class NativeTiledLevel {
public:
    [[nodiscard]] static std::optional<NativeTiledLevel> Prepare(
        std::span<const uint8_t> data, uint32_t width, uint32_t height, uint32_t block_width,
        uint32_t block_height, uint32_t tile_height, std::span<uint8_t> output);
    [[nodiscard]] uint32_t Columns() const noexcept { return columns; }
    [[nodiscard]] uint32_t Rows() const noexcept { return rows; }
    /// Decodes the half-open range [first, end) on the calling thread.
    void DecodeRows(uint32_t first, uint32_t end) const;

private:
    NativeTiledLevel() = default;

    std::span<const uint8_t> data;
    std::span<uint8_t> output;
    uint32_t width;
    uint32_t height;
    uint32_t block_width;
    uint32_t block_height;
    uint32_t tile_height;
    uint32_t columns;
    uint32_t rows;
};

/// Decodes one complete 2D level with native Switch 2 block-linear input. A short footprint or
/// output is rejected before writing so the caller can retain its existing padded fallback.
[[nodiscard]] bool DecompressNativeTiled2D(std::span<const uint8_t> data, uint32_t width,
                                           uint32_t height, uint32_t block_width,
                                           uint32_t block_height, uint32_t tile_height,
                                           std::span<uint8_t> output, DecodeExecution execution);

/// True if no 16-byte block in `data` decodes to alpha below 1.
bool IsOpaque(std::span<const uint8_t> data);

/// What the blocks of an ASTC texture may decode to (ClassifyChannels). The bits are conservative:
/// a set bit means a stand-in must preserve that channel, not that a decoded texel necessarily
/// uses it. Bit 1: some texel may have R, G and B unequal; bit 0: some texel may have alpha below
/// 1 (set from the endpoint mode alone, e.g. for mode 4 even when both endpoints are opaque).
enum class Channels : uint8_t {
    Luminance = 0,      ///< R = G = B and alpha 1 everywhere: luminance endpoints only
    LuminanceAlpha = 1, ///< R = G = B everywhere: luminance and luminance+alpha endpoints
    Rgb = 2,            ///< alpha 1 everywhere
    Rgba = 3,           ///< anything, also HDR endpoints and blocks that decode to the error colour
};

/// Classifies the 16-byte blocks of `data` (footprint `block_width` x `block_height`) by their
/// colour endpoint modes and void-extent colours; stops at the first block that makes it Rgba.
/// All-zero blocks (block-linear padding) are skipped; `empty` (optional) is set when every
/// block was one (the result is then Luminance).
[[nodiscard]] Channels ClassifyChannels(std::span<const uint8_t> data, uint32_t block_width,
                                        uint32_t block_height, bool* empty = nullptr);

} // namespace Tegra::Texture::ASTC
