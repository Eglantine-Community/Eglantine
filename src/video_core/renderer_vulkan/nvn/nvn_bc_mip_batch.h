// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <optional>
#include <span>

#include "video_core/renderer_vulkan/nvn/nvn_astc_gpu.h"
#include "video_core/renderer_vulkan/nvn/nvn_bc_encode.h"

namespace Vulkan::Nvn {

/// One GPU decode dispatch and one encode dispatch for independent ASTC 8x8 mips.
/// Each mip owns one layer of an RGBA8 scratch image and a range of its block buffer.
class AstcBcMipBatch {
public:
    struct Mip {
        AstcGpuDecoder::Level source;
        u32 width;
        u32 height;
    };

    static constexpr size_t WIDE_JOB_COUNT = 8;
    using Job = std::array<u32, 4>;
    using Jobs = std::array<Job, WIDE_JOB_COUNT>;
    struct Plan {
        Jobs decode;
        Jobs encode;
        u32 decode_groups{};
        u32 encode_groups{};
        u64 input_range{};
        u64 output_size{};

        [[nodiscard]] u64 OutputOffset(size_t index) const {
            return u64{encode[index][3]} * 8;
        }
    };

    explicit AstcBcMipBatch(const Device& device, bool wide = false, bool prepare_blocks = false);

    [[nodiscard]] std::optional<Plan> Prepare(std::span<const Mip> mips, u64 input_offset,
                                             u64 input_size) const;
    void Decode(vk::CommandBuffer cmd, const Plan& plan, VkBuffer input, u64 input_offset,
                VkImageView scratch) const;
    void Encode(vk::CommandBuffer cmd, const Plan& plan, const BcScratch& scratch,
                bool refine) const;

private:
    friend class AstcBcAtlas;
    struct Kernel {
        Kernel(const Device& device, std::span<const u32> code, u32 buffer_binding_,
               u32 push_bytes, bool has_job_table = false);
        void Bind(vk::CommandBuffer cmd, VkDescriptorBufferInfo buffer, VkImageView image,
                  const VkDescriptorBufferInfo* job_table = nullptr) const;

        u32 buffer_binding;
        vk::DescriptorSetLayout set_layout;
        vk::PipelineLayout layout;
        vk::DescriptorUpdateTemplate push_template;
        vk::Pipeline pipeline;
    };

    bool wide;
    Kernel decode;
    Kernel encode;
    u64 alignment;
    u64 max_range;
    u32 max_groups_x;
};

/// Packs independent 8x8 ASTC mips into a bounded RGBA8 scratch atlas. Each job keeps its own
/// decode and encode bounds; the BC3 buffer regions remain tightly packed and disjoint.
class AstcBcAtlas {
public:
    using Mip = AstcBcMipBatch::Mip;
    static constexpr size_t MAX_JOBS = 32;
    static constexpr u32 LAYERS = AstcBcMipBatch::WIDE_JOB_COUNT;
    static constexpr u32 LARGE_SIDE = 2048;
    static constexpr u32 LARGE_LAYERS = 3;
    using Job = std::array<u32, 8>;
    using Jobs = std::array<Job, MAX_JOBS>;

    struct Plan {
        Jobs jobs{};
        u64 input_range{};
        u64 output_size{};
        u32 count{};
        u32 decode_groups{};
        u32 encode_groups{};

        [[nodiscard]] u64 OutputOffset(size_t index) const { return u64{jobs[index][6]} * 8; }
        [[nodiscard]] u64 JobBytes() const { return sizeof(Job) * count; }
        [[nodiscard]] VkOffset3D ScratchOffset(size_t index) const {
            return {static_cast<s32>(jobs[index][7] & 2047),
                    static_cast<s32>((jobs[index][7] >> 11) & 2047), 0};
        }
        [[nodiscard]] u32 ScratchLayer(size_t index) const { return jobs[index][7] >> 22; }
    };

    explicit AstcBcAtlas(const Device& device, bool fast_decode = false);
    [[nodiscard]] std::optional<Plan> Prepare(std::span<const Mip> mips, u64 input_offset,
                                             u64 input_size, bool large = false) const;
    [[nodiscard]] std::optional<Plan> PrepareRgba(std::span<const VkExtent2D> dimensions,
                                                bool large = false) const;
    [[nodiscard]] u64 Alignment() const { return alignment; }
    void Decode(vk::CommandBuffer cmd, const Plan& plan, VkBuffer input, u64 input_offset,
                const VkDescriptorBufferInfo& job_table, VkImageView scratch) const;
    void Encode(vk::CommandBuffer cmd, const Plan& plan, const VkDescriptorBufferInfo& job_table,
                const BcScratch& scratch, bool refine) const;

private:
    AstcBcMipBatch::Kernel decode;
    AstcBcMipBatch::Kernel encode;
    u64 alignment;
    u64 max_range;
    u32 max_groups_x;
    u32 decode_group_height;
};

} // namespace Vulkan::Nvn
