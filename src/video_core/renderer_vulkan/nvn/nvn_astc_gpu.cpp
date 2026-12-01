// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <array>
#include <cstdlib>
#include <cstring>

#include "common/common_types.h"
#include "common/logging.h"
#include "video_core/host_shaders/astc_decoder_comp_spv.h"
#include "video_core/host_shaders/nvn_astc_decoder_bounded_comp_spv.h"
#include "video_core/host_shaders/nvn_astc_decoder_four_rows_comp_spv.h"
#include "video_core/host_shaders/nvn_astc_decoder_prepared_comp_spv.h"
#include "video_core/renderer_vulkan/nvn/nvn_astc_gpu.h"
#include "video_core/renderer_vulkan/nvn/nvn_texture_descriptors.h"
#include "video_core/textures/decoders.h"
#include "video_core/vulkan_common/vulkan_device.h"

namespace Vulkan::Nvn {
namespace {

/// The push constant block of astc_decoder.comp.
struct PushConstants {
    std::array<u32, 2> block_dims;
    u32 layer_stride;
    u32 block_size;
    u32 x_shift;
    u32 block_height;
    u32 block_height_mask;
    u32 native_tiling;
};
static_assert(sizeof(PushConstants) == 32);
struct BoundedPushConstants {
    PushConstants layout;
    std::array<u32, 2> level_blocks;
};
static_assert(sizeof(BoundedPushConstants) == 40);

constexpr u32 BINDING_INPUT = 0;
constexpr u32 BINDING_OUTPUT = 1;

/// ASTC blocks are 16 bytes; the stride of a row of blocks decides how many GOBs a tile row has.
constexpr u32 ASTC_BLOCK_BYTES = 16;

} // Anonymous namespace

u32 AstcGpuDecoder::Level::BlockRowsPerTile() const {
    return Tegra::Texture::GOB_SIZE_Y << tile_height;
}

u32 AstcGpuDecoder::Level::TileRowBytes() const {
    const u32 stride = columns * ASTC_BLOCK_BYTES;
    const u32 gobs = (stride + Tegra::Texture::GOB_SIZE_X - 1) >> Tegra::Texture::GOB_SIZE_X_SHIFT;
    return gobs << (Tegra::Texture::GOB_SIZE_SHIFT + tile_height + tile_depth);
}

bool AstcGpuDecoder::Supported(const Device& device) {
    static const bool disabled = [] {
        const char* value = std::getenv("EDEN_NX2_NVN_NO_ASTC_GPU");
        return value != nullptr && *value != '\0' && std::strcmp(value, "0") != 0;
    }();
    if (disabled || !device.IsKhrPushDescriptorSupported() || device.MaxPushDescriptors() < 2) {
        return false;
    }
    return device.IsFormatSupported(VIEW_FORMAT, VK_FORMAT_FEATURE_STORAGE_IMAGE_BIT,
                                    FormatType::Optimal);
}

AstcGpuDecoder::AstcGpuDecoder(const Device& device_, bool check_grid_, bool fixed_8x8,
                               LargeBlockKernel large_block)
    : device{device_}, check_grid{check_grid_} {
    offset_alignment = (std::max)(device.GetStorageBufferAlignment(), u64{16});
    max_range = device.GetMaxStorageBufferRange();
    const vk::Device& logical = device.GetLogical();
    const std::array<VkDescriptorSetLayoutBinding, 2> bindings{{
        {
            .binding = BINDING_INPUT,
            .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,
            .descriptorCount = 1,
            .stageFlags = VK_SHADER_STAGE_COMPUTE_BIT,
            .pImmutableSamplers = nullptr,
        },
        {
            .binding = BINDING_OUTPUT,
            .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_IMAGE,
            .descriptorCount = 1,
            .stageFlags = VK_SHADER_STAGE_COMPUTE_BIT,
            .pImmutableSamplers = nullptr,
        },
    }};
    set_layout = logical.CreateDescriptorSetLayout({
        .sType = VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO,
        .pNext = nullptr,
        .flags = VK_DESCRIPTOR_SET_LAYOUT_CREATE_PUSH_DESCRIPTOR_BIT_KHR,
        .bindingCount = static_cast<u32>(bindings.size()),
        .pBindings = bindings.data(),
    });
    const VkPushConstantRange push_range{
        .stageFlags = VK_SHADER_STAGE_COMPUTE_BIT,
        .offset = 0,
        .size = static_cast<u32>(check_grid ? sizeof(BoundedPushConstants) : sizeof(PushConstants)),
    };
    pipeline_layout = logical.CreatePipelineLayout({
        .sType = VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO,
        .pNext = nullptr,
        .flags = 0,
        .setLayoutCount = 1,
        .pSetLayouts = set_layout.address(),
        .pushConstantRangeCount = 1,
        .pPushConstantRanges = &push_range,
    });
    push_template = TexturePushDescriptors::CreateTemplate(device, *pipeline_layout,
                                                          BINDING_INPUT, BINDING_OUTPUT);
    const std::span<const u32> code =
        check_grid ? std::span<const u32>{NVN_ASTC_DECODER_BOUNDED_COMP_SPV}
                   : std::span<const u32>{ASTC_DECODER_COMP_SPV};
    module = logical.CreateShaderModule({
        .sType = VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO,
        .pNext = nullptr,
        .flags = 0,
        .codeSize = static_cast<u32>(code.size_bytes()),
        .pCode = code.data(),
    });
    const auto create_pipeline = [&](VkShaderModule shader,
                                     const VkSpecializationInfo* specialization) {
        const VkComputePipelineCreateInfo info{
            .sType = VK_STRUCTURE_TYPE_COMPUTE_PIPELINE_CREATE_INFO,
            .pNext = nullptr,
            .flags = 0,
            .stage{
                .sType = VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO,
                .pNext = nullptr,
                .flags = 0,
                .stage = VK_SHADER_STAGE_COMPUTE_BIT,
                .module = shader,
                .pName = "main",
                .pSpecializationInfo = specialization,
            },
            .layout = *pipeline_layout,
            .basePipelineHandle = {},
            .basePipelineIndex = 0,
        };
        // The decoder builds concurrently with the replay and present pipelines. The shared
        // VkPipelineCache needs external synchronization and would serialize those builds.
        return logical.CreateComputePipeline(info, VK_NULL_HANDLE);
    };
    pipeline = create_pipeline(*module, nullptr);
    const bool prepared = large_block == LargeBlockKernel::PreparedFourRows && device.IsNvidia();
    if (check_grid && (fixed_8x8 || prepared)) {
        const VkBool32 enabled = VK_TRUE;
        const VkSpecializationMapEntry block_dimensions{.constantID = 0, .size = sizeof(enabled)};
        const VkSpecializationInfo specialization{
            .mapEntryCount = 1,
            .pMapEntries = &block_dimensions,
            .dataSize = sizeof(enabled),
            .pData = &enabled,
        };
        if (fixed_8x8) {
            try {
                pipeline_8x8 = create_pipeline(*module, &specialization);
                LOG_INFO(Render_Vulkan, "[nvn] ASTC fixed 8x8 decoder ready");
            } catch (const vk::Exception& exception) {
                LOG_WARNING(Render_Vulkan, "[nvn] ASTC fixed 8x8 decoder unavailable: {}",
                            exception.what());
            }
        }
        if (large_block != LargeBlockKernel::Standard && device.IsNvidia()) {
            const auto large_code =
                prepared ? std::span<const u32>{NVN_ASTC_DECODER_PREPARED_COMP_SPV}
                         : std::span<const u32>{NVN_ASTC_DECODER_FOUR_ROWS_COMP_SPV};
            try {
                const auto shader = logical.CreateShaderModule({
                    .sType = VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO,
                    .codeSize = large_code.size_bytes(),
                    .pCode = large_code.data(),
                });
                pipeline_four_rows = create_pipeline(*shader, &specialization);
                if (prepared) {
                    LOG_INFO(Render_Vulkan, "[nvn] ASTC prepared 8x4 decoder ready");
                }
            } catch (const vk::Exception& exception) {
                LOG_WARNING(Render_Vulkan, "[nvn] ASTC 8x4 workgroups unavailable: {}",
                            exception.what());
            }
        }
    }
}

AstcGpuDecoder::~AstcGpuDecoder() = default;

AstcGpuDecoder::DispatchPipeline AstcGpuDecoder::PipelineFor(const Level& level) const {
    if (level.block_width == 8 && level.block_height == 8) {
        constexpr u64 MIN_BLOCKS_FOR_FOUR_ROWS = 4096;
        if (pipeline_four_rows && u64{level.columns} * level.rows >= MIN_BLOCKS_FOR_FOUR_ROWS) {
            return {*pipeline_four_rows, 4};
        }
        if (pipeline_8x8) {
            return {*pipeline_8x8, 8};
        }
    }
    return {*pipeline, 8};
}

std::vector<vk::ImageView> AstcGpuDecoder::Record(vk::CommandBuffer cmd, VkBuffer input,
                                                  u64 input_offset, u64 input_size, VkImage image,
                                                  std::span<const Level> levels,
                                                  VkFormat view_format) const {
    static constexpr VkImageViewUsageCreateInfo STORAGE_USAGE{
        .sType = VK_STRUCTURE_TYPE_IMAGE_VIEW_USAGE_CREATE_INFO,
        .pNext = nullptr,
        .usage = VK_IMAGE_USAGE_STORAGE_BIT,
    };
    std::vector<vk::ImageView> views;
    views.reserve(levels.size());
    VkPipeline bound = VK_NULL_HANDLE;
    for (const Level& level : levels) {
        const DispatchPipeline selected = PipelineFor(level);
        if (selected.pipeline != bound) {
            cmd.BindPipeline(VK_PIPELINE_BIND_POINT_COMPUTE, selected.pipeline);
            bound = selected.pipeline;
        }
        views.push_back(device.GetLogical().CreateImageView({
            .sType = VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO,
            .pNext = &STORAGE_USAGE,
            .flags = 0,
            .image = image,
            .viewType = VK_IMAGE_VIEW_TYPE_2D_ARRAY,
            .format = view_format,
            .components{
                .r = VK_COMPONENT_SWIZZLE_IDENTITY,
                .g = VK_COMPONENT_SWIZZLE_IDENTITY,
                .b = VK_COMPONENT_SWIZZLE_IDENTITY,
                .a = VK_COMPONENT_SWIZZLE_IDENTITY,
            },
            .subresourceRange{
                .aspectMask = VK_IMAGE_ASPECT_COLOR_BIT,
                .baseMipLevel = level.level,
                .levelCount = 1,
                .baseArrayLayer = 0,
                .layerCount = VK_REMAINING_ARRAY_LAYERS,
            },
        }));
        DispatchLevel(cmd, input, input_offset, input_size, *views.back(), level,
                      selected.rows_per_group);
    }
    return views;
}

void AstcGpuDecoder::RecordIntoView(vk::CommandBuffer cmd, VkBuffer input, u64 input_offset,
                                  u64 input_size, VkImageView view, const Level& level) const {
    const DispatchPipeline selected = PipelineFor(level);
    cmd.BindPipeline(VK_PIPELINE_BIND_POINT_COMPUTE, selected.pipeline);
    DispatchLevel(cmd, input, input_offset, input_size, view, level, selected.rows_per_group);
}

void AstcGpuDecoder::DispatchLevel(vk::CommandBuffer cmd, VkBuffer input, u64 input_offset,
                                 u64 input_size, VkImageView view, const Level& level,
                                 u32 rows_per_group) const {
    const u64 binding_offset = input_offset + level.offset;
    const TexturePushDescriptors descriptors{
        .buffer = {input, binding_offset, (std::min)(input_size - level.offset, max_range)},
        .image = {VK_NULL_HANDLE, view, VK_IMAGE_LAYOUT_GENERAL},
    };
    descriptors.Push(cmd, *pipeline_layout, *push_template, BINDING_INPUT, BINDING_OUTPUT);
    // The shader's addressing is block_linear_unswizzle_2d's: a row of blocks is `stride`
    // bytes (rounded up to whole 64-byte GOB columns), a tile is 2^tile_height GOBs tall.
    const u32 x_shift = Tegra::Texture::GOB_SIZE_SHIFT + level.tile_height + level.tile_depth;
    const PushConstants constants{
        .block_dims = {level.block_width, level.block_height},
        .layer_stride = level.layer_stride,
        .block_size = level.TileRowBytes(),
        .x_shift = x_shift,
        .block_height = level.tile_height,
        .block_height_mask = (1u << level.tile_height) - 1u,
        .native_tiling = 1,
    };
    if (check_grid) {
        const BoundedPushConstants bounds{constants, {level.columns, level.rows}};
        cmd.PushConstants(*pipeline_layout, VK_SHADER_STAGE_COMPUTE_BIT, bounds);
    } else {
        cmd.PushConstants(*pipeline_layout, VK_SHADER_STAGE_COMPUTE_BIT, constants);
    }
    if (rows_per_group == 4) {
        four_row_dispatches.fetch_add(1, std::memory_order_relaxed);
    }
    cmd.Dispatch((level.columns + 7) / 8, (level.rows + rows_per_group - 1) / rows_per_group,
                 level.layers);
}

} // namespace Vulkan::Nvn
