// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <cstdint>
#include <limits>

#include "common/alignment.h"
#include "video_core/host_shaders/nvn_astc_decoder_atlas_comp_spv.h"
#include "video_core/host_shaders/nvn_astc_decoder_fast_atlas_comp_spv.h"
#include "video_core/host_shaders/nvn_astc_decoder_mip_batch_comp_spv.h"
#include "video_core/host_shaders/nvn_astc_decoder_mip_batch_prepared_comp_spv.h"
#include "video_core/host_shaders/nvn_astc_decoder_mip_batch_prepared_wide_comp_spv.h"
#include "video_core/host_shaders/nvn_astc_decoder_mip_batch_wide_comp_spv.h"
#include "video_core/host_shaders/nvn_bc_encoder_mip_batch_comp_spv.h"
#include "video_core/host_shaders/nvn_bc_encoder_mip_batch_wide_comp_spv.h"
#include "video_core/host_shaders/nvn_bc_encoder_atlas_comp_spv.h"
#include "video_core/renderer_vulkan/nvn/nvn_bc_mip_batch.h"
#include "video_core/renderer_vulkan/nvn/nvn_texture_descriptors.h"
#include "video_core/textures/decoders.h"
#include "video_core/vulkan_common/vulkan_device.h"

namespace Vulkan::Nvn {
namespace {

struct EncodePush {
    std::array<AstcBcMipBatch::Job, BC_MIP_BATCH_MAX> jobs;
    u32 refine;
};
static_assert(BC_MIP_BATCH_MAX == 4);
static_assert(sizeof(AstcBcMipBatch::Jobs) == 128);
static_assert(sizeof(EncodePush) == 68);
constexpr u32 WIDE_PUSH_BYTES = sizeof(AstcBcMipBatch::Jobs);
constexpr u32 DECODE_PUSH_BYTES = sizeof(AstcBcMipBatch::Job) * BC_MIP_BATCH_MAX;
constexpr u32 ENCODE_PUSH_BYTES = sizeof(EncodePush);
constexpr u32 ENCODE_REFINE_BIT = 0x80000000;
static_assert(BC_MIP_BATCH_SIDE < ENCODE_REFINE_BIT);

bool ValidMip(const AstcBcMipBatch::Mip& mip, u64 readable, u32 side = BC_MIP_BATCH_SIDE) {
    const auto& [source, width, height] = mip;
    return width > 0 && height > 0 && width <= side && height <= side &&
           source.layers == 1 && source.block_width == 8 && source.block_height == 8 &&
           source.tile_height <= 5 && source.tile_depth == 0 &&
           source.columns == Common::DivideUp(width, 8u) &&
           source.rows == Common::DivideUp(height, 8u) && source.offset % 16 == 0 &&
           source.offset < readable;
}

u64 TiledSpan(const AstcGpuDecoder::Level& source) {
    return u64{Common::DivideUp(source.rows, source.BlockRowsPerTile())} * source.TileRowBytes();
}

std::span<const u32> MipDecodeShader(bool wide, bool prepare_blocks) {
    if (prepare_blocks) {
        return wide ? std::span<const u32>{NVN_ASTC_DECODER_MIP_BATCH_PREPARED_WIDE_COMP_SPV}
                    : std::span<const u32>{NVN_ASTC_DECODER_MIP_BATCH_PREPARED_COMP_SPV};
    }
    return wide ? std::span<const u32>{NVN_ASTC_DECODER_MIP_BATCH_WIDE_COMP_SPV}
                : std::span<const u32>{NVN_ASTC_DECODER_MIP_BATCH_COMP_SPV};
}

} // namespace

AstcBcMipBatch::Kernel::Kernel(const Device& device, std::span<const u32> code,
                              u32 buffer_binding_, u32 push_bytes, bool has_job_table)
    : buffer_binding{buffer_binding_} {
    const auto& logical = device.GetLogical();
    const std::array<VkDescriptorSetLayoutBinding, 3> bindings{{
        {buffer_binding, VK_DESCRIPTOR_TYPE_STORAGE_BUFFER, 1, VK_SHADER_STAGE_COMPUTE_BIT},
        {1u - buffer_binding, VK_DESCRIPTOR_TYPE_STORAGE_IMAGE, 1, VK_SHADER_STAGE_COMPUTE_BIT},
        {2, VK_DESCRIPTOR_TYPE_STORAGE_BUFFER, 1, VK_SHADER_STAGE_COMPUTE_BIT},
    }};
    set_layout = logical.CreateDescriptorSetLayout({
        .sType = VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO,
        .flags = VK_DESCRIPTOR_SET_LAYOUT_CREATE_PUSH_DESCRIPTOR_BIT_KHR,
        .bindingCount = has_job_table ? 3u : 2u,
        .pBindings = bindings.data(),
    });
    const VkPushConstantRange range{VK_SHADER_STAGE_COMPUTE_BIT, 0, push_bytes};
    layout = logical.CreatePipelineLayout({
        .sType = VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO,
        .setLayoutCount = 1,
        .pSetLayouts = set_layout.address(),
        .pushConstantRangeCount = 1,
        .pPushConstantRanges = &range,
    });
    if (!has_job_table) {
        push_template = TexturePushDescriptors::CreateTemplate(device, *layout, buffer_binding,
                                                               1u - buffer_binding);
    }
    const auto module = logical.CreateShaderModule({
        .sType = VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO,
        .codeSize = code.size_bytes(),
        .pCode = code.data(),
    });
    pipeline = logical.CreateComputePipeline({
        .sType = VK_STRUCTURE_TYPE_COMPUTE_PIPELINE_CREATE_INFO,
        .stage{
            .sType = VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO,
            .stage = VK_SHADER_STAGE_COMPUTE_BIT,
            .module = *module,
            .pName = "main",
        },
        .layout = *layout,
    }, VK_NULL_HANDLE);
}

void AstcBcMipBatch::Kernel::Bind(vk::CommandBuffer cmd, VkDescriptorBufferInfo buffer,
                                VkImageView image, const VkDescriptorBufferInfo* job_table) const {
    cmd.BindPipeline(VK_PIPELINE_BIND_POINT_COMPUTE, *pipeline);
    const TexturePushDescriptors descriptors{
        .buffer = buffer,
        .image = {VK_NULL_HANDLE, image, VK_IMAGE_LAYOUT_GENERAL},
    };
    if (!job_table) {
        descriptors.Push(cmd, *layout, *push_template, buffer_binding, 1u - buffer_binding);
        return;
    }
    const std::array<VkWriteDescriptorSet, 3> writes{{
        {
            .sType = VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
            .dstBinding = buffer_binding,
            .descriptorCount = 1,
            .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,
            .pBufferInfo = &descriptors.buffer,
        },
        {
            .sType = VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
            .dstBinding = 1u - buffer_binding,
            .descriptorCount = 1,
            .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_IMAGE,
            .pImageInfo = &descriptors.image,
        },
        {
            .sType = VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
            .dstBinding = 2,
            .descriptorCount = 1,
            .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,
            .pBufferInfo = job_table,
        },
    }};
    cmd.PushDescriptorSetKHR(VK_PIPELINE_BIND_POINT_COMPUTE, *layout, 0, writes);
}

AstcBcMipBatch::AstcBcMipBatch(const Device& device, bool wide_, bool prepare_blocks)
    : wide{wide_},
      decode{device, MipDecodeShader(wide, prepare_blocks), 0,
             wide ? WIDE_PUSH_BYTES : DECODE_PUSH_BYTES},
      encode{device,
             wide ? std::span<const u32>{NVN_BC_ENCODER_MIP_BATCH_WIDE_COMP_SPV}
                  : std::span<const u32>{NVN_BC_ENCODER_MIP_BATCH_COMP_SPV},
             1, wide ? WIDE_PUSH_BYTES : ENCODE_PUSH_BYTES},
      alignment{(std::max)(device.GetStorageBufferAlignment(), u64{16})},
      max_range{device.GetMaxStorageBufferRange()},
      max_groups_x{device.GetMaxComputeWorkGroupCount()[0]} {}

std::optional<AstcBcMipBatch::Plan>
AstcBcMipBatch::Prepare(std::span<const Mip> mips, u64 input_offset, u64 input_size) const {
    const size_t capacity = wide ? WIDE_JOB_COUNT : BC_MIP_BATCH_MAX;
    if (mips.empty() || mips.size() > capacity || input_offset % alignment != 0) {
        return std::nullopt;
    }
    const u64 readable = (std::min)({input_size, max_range, u64{std::numeric_limits<u32>::max()}});
    Plan plan{};
    for (auto& job : plan.decode) {
        job[0] = std::numeric_limits<u32>::max();
    }
    for (auto& job : plan.encode) {
        job[0] = std::numeric_limits<u32>::max();
    }
    for (size_t i = 0; i < mips.size(); ++i) {
        const auto& [source, width, height] = mips[i];
        if (!ValidMip(mips[i], readable)) {
            return std::nullopt;
        }
        const u64 source_size = TiledSpan(source);
        if (source_size > readable - source.offset) {
            return std::nullopt;
        }
        const u32 x_shift = Tegra::Texture::GOB_SIZE_SHIFT + source.tile_height;
        plan.decode[i] = {plan.decode_groups, source.columns | (source.rows << 16),
                          static_cast<u32>(source.offset), source.tile_height | (x_shift << 8)};
        plan.encode[i] = {plan.encode_groups, width, height,
                          static_cast<u32>(plan.output_size / 8)};
        plan.decode_groups += Common::DivideUp(source.columns, 8u) *
                              Common::DivideUp(source.rows, 8u);
        plan.encode_groups += Common::DivideUp(width, 32u) * Common::DivideUp(height, 32u);
        plan.input_range = (std::max)(plan.input_range, source.offset + source_size);
        plan.output_size += BcBlocksSize(width, height, 1, 16);
    }
    if (plan.output_size > max_range || plan.decode_groups > max_groups_x ||
        plan.encode_groups > max_groups_x) {
        return std::nullopt;
    }
    return plan;
}

void AstcBcMipBatch::Decode(vk::CommandBuffer cmd, const Plan& plan, VkBuffer input,
                           u64 input_offset, VkImageView scratch) const {
    decode.Bind(cmd, {input, input_offset, plan.input_range}, scratch);
    const u32 push_size = wide ? WIDE_PUSH_BYTES : DECODE_PUSH_BYTES;
    cmd.PushConstants(*decode.layout, VK_SHADER_STAGE_COMPUTE_BIT, 0, push_size, plan.decode.data());
    cmd.Dispatch(plan.decode_groups, 1, 1);
}

void AstcBcMipBatch::Encode(vk::CommandBuffer cmd, const Plan& plan, const BcScratch& scratch,
                           bool refine) const {
    encode.Bind(cmd, {*scratch.blocks, 0, plan.output_size}, *scratch.view);
    if (wide) {
        auto jobs = plan.encode;
        if (refine) {
            jobs[0][1] |= ENCODE_REFINE_BIT;
        }
        cmd.PushConstants(*encode.layout, VK_SHADER_STAGE_COMPUTE_BIT, jobs);
    } else {
        EncodePush push{.refine = static_cast<u32>(refine)};
        std::copy_n(plan.encode.begin(), push.jobs.size(), push.jobs.begin());
        cmd.PushConstants(*encode.layout, VK_SHADER_STAGE_COMPUTE_BIT, push);
    }
    cmd.Dispatch(plan.encode_groups, 1, 1);
}

AstcBcAtlas::AstcBcAtlas(const Device& device, bool fast_decode)
    : decode{device, fast_decode ? std::span<const u32>{NVN_ASTC_DECODER_FAST_ATLAS_COMP_SPV}
                                 : std::span<const u32>{NVN_ASTC_DECODER_ATLAS_COMP_SPV},
             0, sizeof(u32), true},
      encode{device, NVN_BC_ENCODER_ATLAS_COMP_SPV, 1, sizeof(std::array<u32, 2>), true},
      alignment{(std::max)(device.GetStorageBufferAlignment(), u64{16})},
      max_range{device.GetMaxStorageBufferRange()},
      max_groups_x{device.GetMaxComputeWorkGroupCount()[0]},
      decode_group_height{fast_decode ? 4u : 8u} {}

std::optional<AstcBcAtlas::Plan> AstcBcAtlas::Prepare(std::span<const Mip> mips, u64 input_offset,
                                                    u64 input_size, bool large) const {
    if (mips.empty() || mips.size() > MAX_JOBS || input_offset % alignment != 0) {
        return std::nullopt;
    }
    const u64 readable = (std::min)({input_size, max_range, u64{std::numeric_limits<u32>::max()}});
    std::array<VkExtent2D, MAX_JOBS> dimensions;
    for (size_t i = 0; i < mips.size(); ++i) {
        if (!ValidMip(mips[i], readable, large ? LARGE_SIDE : BC_MIP_BATCH_SIDE)) {
            return std::nullopt;
        }
        dimensions[i] = {mips[i].width, mips[i].height};
    }
    auto plan = PrepareRgba(std::span{dimensions}.first(mips.size()), large);
    if (!plan) {
        return std::nullopt;
    }
    for (size_t i = 0; i < mips.size(); ++i) {
        const auto& source = mips[i].source;
        const u64 source_size = TiledSpan(source);
        if (source_size > readable - source.offset) {
            return std::nullopt;
        }
        plan->jobs[i][0] = plan->decode_groups;
        plan->jobs[i][4] = static_cast<u32>(source.offset);
        plan->jobs[i][5] = source.tile_height;
        plan->decode_groups += Common::DivideUp(source.columns, 8u) *
                               Common::DivideUp(source.rows, decode_group_height);
        plan->input_range = (std::max)(plan->input_range, source.offset + source_size);
    }
    if (plan->decode_groups > max_groups_x) {
        return std::nullopt;
    }
    return plan;
}

std::optional<AstcBcAtlas::Plan> AstcBcAtlas::PrepareRgba(
    std::span<const VkExtent2D> dimensions, bool large) const {
    static_assert(LARGE_SIDE == 2048 && LARGE_LAYERS <= LAYERS && sizeof(Job) == 32);
    if (dimensions.empty() || dimensions.size() > MAX_JOBS ||
        sizeof(Job) * dimensions.size() > max_range) {
        return std::nullopt;
    }
    struct Rect {
        size_t job;
        u32 width;
        u32 height;
    };
    std::array<Rect, MAX_JOBS> rectangles;
    Plan plan{.count = static_cast<u32>(dimensions.size())};
    const u32 side = large ? LARGE_SIDE : BC_MIP_BATCH_SIDE;
    const u32 layers = large ? LARGE_LAYERS : LAYERS;
    u64 texels = 0;
    for (size_t i = 0; i < dimensions.size(); ++i) {
        const auto [width, height] = dimensions[i];
        if (width == 0 || height == 0 || width > side || height > side) {
            return std::nullopt;
        }
        const Rect padded{i, Common::AlignUp(width, 8u), Common::AlignUp(height, 8u)};
        rectangles[i] = padded;
        texels += u64{padded.width} * padded.height;
        plan.jobs[i] = {0, plan.encode_groups, width, height, 0, 0,
                        static_cast<u32>(plan.output_size / 8), 0};
        plan.encode_groups += Common::DivideUp(width, 32u) * Common::DivideUp(height, 32u);
        plan.output_size += BcBlocksSize(width, height, 1, 16);
    }
    // Bound a wave and leave room for irregular jobs in the additional scratch layers.
    const u64 max_texels = u64{side} * side * (large ? LARGE_LAYERS : 4);
    if (texels > max_texels || plan.output_size > max_range || plan.encode_groups > max_groups_x) {
        return std::nullopt;
    }
    const auto sorted = std::span{rectangles}.first(dimensions.size());
    std::ranges::sort(sorted, [](const Rect& lhs, const Rect& rhs) {
        if (lhs.height != rhs.height) {
            return lhs.height > rhs.height;
        }
        return lhs.width != rhs.width ? lhs.width > rhs.width : lhs.job < rhs.job;
    });
    struct Shelf {
        u32 x;
        u32 y;
        u32 layer;
    };
    std::array<Shelf, MAX_JOBS> shelves;
    std::array<u32, LAYERS> next_y{};
    const auto available_layers = std::span{next_y}.first(layers);
    size_t shelf_count = 0;
    for (const Rect& rect : sorted) {
        const auto active = std::span{shelves}.first(shelf_count);
        auto shelf = std::ranges::find_if(active, [&](const Shelf& row) {
            return rect.width <= side - row.x;
        });
        // Heights are sorted descending, so every established shelf is tall enough.
        Shelf* row{};
        if (shelf == active.end()) {
            const auto available = std::ranges::find_if(available_layers, [&](u32 y) {
                return rect.height <= side - y;
            });
            if (available == available_layers.end()) {
                return std::nullopt;
            }
            row = &shelves[shelf_count++];
            *row = {0, *available, static_cast<u32>(available - available_layers.begin())};
            *available += rect.height;
        } else {
            row = &*shelf;
        }
        plan.jobs[rect.job][7] = row->x | (row->y << 11) | (row->layer << 22);
        row->x += rect.width;
    }
    return plan;
}

void AstcBcAtlas::Decode(vk::CommandBuffer cmd, const Plan& plan, VkBuffer input, u64 input_offset,
                         const VkDescriptorBufferInfo& job_table, VkImageView scratch) const {
    decode.Bind(cmd, {input, input_offset, plan.input_range}, scratch, &job_table);
    cmd.PushConstants(*decode.layout, VK_SHADER_STAGE_COMPUTE_BIT, plan.count);
    cmd.Dispatch(plan.decode_groups, 1, 1);
}

void AstcBcAtlas::Encode(vk::CommandBuffer cmd, const Plan& plan,
                         const VkDescriptorBufferInfo& job_table, const BcScratch& scratch,
                         bool refine) const {
    encode.Bind(cmd, {*scratch.blocks, 0, plan.output_size}, *scratch.view, &job_table);
    const std::array<u32, 2> push{plan.count, static_cast<u32>(refine)};
    cmd.PushConstants(*encode.layout, VK_SHADER_STAGE_COMPUTE_BIT, push);
    cmd.Dispatch(plan.encode_groups, 1, 1);
}

} // namespace Vulkan::Nvn
