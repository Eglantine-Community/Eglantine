// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <atomic>
#include <memory>
#include <span>
#include <utility>
#include <vector>

#include "common/common_types.h"
#include "video_core/renderer_vulkan/nvn/nvn_pool_mirror.h"
#include "video_core/vulkan_common/vulkan_wrapper.h"

namespace Vulkan::Nvn {

struct Pool;

struct AliasPart {
    u64 begin;
    u64 end;
    u64 target;
    u32 owner;

    bool operator==(const AliasPart&) const = default;
};

void AddAliasPart(std::vector<AliasPart>& parts, const AliasPart& part,
                  std::vector<std::pair<u64, u64>>& gaps);

struct VirtualInputWindow {
    u64 begin;
    u64 end;

    bool operator==(const VirtualInputWindow&) const = default;
};

inline constexpr u64 VIRTUAL_INPUT_ALIGNMENT = u64{2} << 20;

[[nodiscard]] VirtualInputWindow PlanVirtualInputWindow(u64 begin, u64 end, u64 pool_size,
                                                        std::span<const VirtualInputWindow> live);

struct VirtualInput {
    struct Source {
        Pool* pool{};
        u64 track_id{};
        std::shared_ptr<const std::atomic<u64>> write_epoch;
        u64 epoch_clean{~u64{0}};
        std::vector<u32> pieces;
    };
    struct Piece {
        u64 offset{};
        u64 size{};
        Pool* pool{};
        u64 pool_offset{};
        u64 pool_address{};
        VkBuffer buffer{};

        bool operator==(const Piece&) const = default;
    };

    Pool* pool{};
    u64 begin{};
    u64 end{};
    std::shared_ptr<vk::Buffer> buffer;
    u64 device_address{};
    MirrorPages pages;
    MirrorPages wanted;
    std::vector<Piece> pieces;
    std::vector<Source> sources;
    std::vector<std::pair<u64, u64>> covered;
    std::vector<std::pair<u64, u64>> alias_gaps;
    bool written_through{false};
    bool layout_stale{true};
    bool filled{false};
    u64 last_present{};
    u64 last_seq{};
    u64 kept_seq{~u64{0}};

    [[nodiscard]] u64 Size() const noexcept {
        return end - begin;
    }
    [[nodiscard]] bool Covers(u64 offset, u64 size) const;
    [[nodiscard]] std::span<const Piece> PiecesIn(u64 offset, u64 size) const;
    void IndexPieces();
    void SetPieces(std::vector<Piece> next);
    void InvalidatePool(const Pool& source, u64 offset, u64 size);
    void ForgetPool(const Pool& source);
    void NoteRawWrite(bool through);
};

}
