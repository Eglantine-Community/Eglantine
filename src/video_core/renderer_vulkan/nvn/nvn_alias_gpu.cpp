// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <cstddef>
#include <cstdlib>
#include <cstring>
#include <exception>
#include <span>
#include <tuple>

#include "common/common_types.h"
#include "common/logging.h"
#include "video_core/host_shaders/nvn_alias_gather_images_comp_spv.h"
#include "video_core/host_shaders/nvn_alias_gather_mixed_images_comp_spv.h"
#include "video_core/host_shaders/nvn_alias_gather_words_comp_spv.h"
#include "video_core/host_shaders/nvn_alias_transfer_comp_spv.h"
#include "video_core/host_shaders/nvn_alias_transfer_words_comp_spv.h"
#include "video_core/renderer_vulkan/nvn/nvn_alias_gpu.h"
#include "video_core/vulkan_common/vulkan_device.h"

namespace Vulkan::Nvn {
namespace {

/// The push constant block of nvn_alias_transfer.comp.
struct PushConstants {
    u32 mode;
    u32 tight_offset;
    u32 window_offset;
    u32 window_size;
    s32 piece_base;
    u32 cols;
    u32 rows;
    u32 slices;
    u32 bytes_per_texel;
    u32 tile_height;
    u32 tile_depth;
    u32 pitch;
};
static_assert(sizeof(PushConstants) == 48);
static_assert(sizeof(AliasTransferGpu::GatherPiece) == 24);
static_assert(offsetof(AliasTransferGpu::GatherConstants, sources) == 28);
static_assert(sizeof(AliasTransferGpu::GatherConstants) == 124);

constexpr u32 WORKGROUP_SIZE = 256;
constexpr u32 MAX_GROUPS_X = 65535;
constexpr u32 GOB_BYTES = 512;
constexpr u32 WORD_BYTES = 8;
constexpr u32 WORDS_PER_GOB = GOB_BYTES / WORD_BYTES;
constexpr u32 MAX_COVERAGE_GOBS = 2048;
constexpr u64 ALL_GOB_WORDS = ~u64{0};

constexpr auto GOB_RECTANGLE_WORDS = [] {
    std::array<std::array<u64, 9>, 9> masks{};
    for (u32 height = 1; height <= 8; ++height) {
        for (u32 width = 1; width <= 8; ++width) {
            for (u32 y = 0; y < height; ++y) {
                for (u32 x = 0; x < width; ++x) {
                    const u32 xb = x * WORD_BYTES;
                    const u32 swizzled_x = (xb & 15) | ((xb & 16) << 1) | ((xb & 32) << 3);
                    const u32 swizzled_y = ((y & 1) << 4) | ((y & 2) << 5) | ((y & 4) << 5);
                    u32 address = swizzled_x | swizzled_y;
                    const u32 swap = ((address >> 5) ^ (address >> 6)) & 1;
                    address ^= (swap << 5) ^ (swap << 6);
                    masks[height][width] |= u64{1} << (address / WORD_BYTES);
                }
            }
        }
    }
    return masks;
}();
static_assert(GOB_RECTANGLE_WORDS[8][8] == ALL_GOB_WORDS);

void DispatchAliasGrid(vk::CommandBuffer cmd, u64 texels) {
    const u64 groups = (texels + WORKGROUP_SIZE - 1) / WORKGROUP_SIZE;
    cmd.Dispatch(static_cast<u32>((std::min<u64>)(groups, MAX_GROUPS_X)),
                 static_cast<u32>((groups + MAX_GROUPS_X - 1) / MAX_GROUPS_X), 1);
}

void DispatchGatherGrid(vk::CommandBuffer cmd, const AliasTransferGpu::GatherConstants& constants) {
    const u32 rows = constants.destination.extent >> 16;
    const u32 tight_cols = constants.destination.layout_bits >> 16;
    DispatchAliasGrid(cmd, static_cast<u64>(tight_cols) * rows);
}

vk::Pipeline CreateAliasPipeline(const vk::Device& logical, VkPipelineLayout layout,
                                 std::span<const u32> code) {
    const vk::ShaderModule module = logical.CreateShaderModule({
        .sType = VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO,
        .pNext = nullptr,
        .flags = 0,
        .codeSize = static_cast<u32>(code.size_bytes()),
        .pCode = code.data(),
    });
    return logical.CreateComputePipeline(
        VkComputePipelineCreateInfo{
            .sType = VK_STRUCTURE_TYPE_COMPUTE_PIPELINE_CREATE_INFO,
            .pNext = nullptr,
            .flags = 0,
            .stage{
                .sType = VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO,
                .pNext = nullptr,
                .flags = 0,
                .stage = VK_SHADER_STAGE_COMPUTE_BIT,
                .module = *module,
                .pName = "main",
                .pSpecializationInfo = nullptr,
            },
            .layout = layout,
            .basePipelineHandle = {},
            .basePipelineIndex = 0,
        },
        // The shared pipeline cache is externally synchronized. These small host kernels
        // compile independently of the guest pipelines.
        VK_NULL_HANDLE);
}

} // Anonymous namespace

bool AliasTransferGpu::Supported(const Device& device) {
    return device.IsKhrPushDescriptorSupported() && device.MaxPushDescriptors() >= 1 &&
           device.IsStorageBuffer8BitAccessSupported();
}

u32 AliasTransferGpu::CoveredGatherSources(const GatherConstants& constants) {
    if (constants.count < 2 || constants.count > constants.sources.size()) {
        return 0;
    }
    const auto sources = std::span{constants.sources}.first(constants.count);
    u32 used_gobs = 0;
    u32 visited_gobs = 0;
    for (const GatherPiece& source : sources) {
        const u32 cols = source.extent & 0xFFFF;
        const u32 rows = source.extent >> 16;
        const u32 tile_height = source.layout_bits & 7;
        if (cols == 0 || rows == 0 || tile_height > 5 ||
            source.layout_bits != ((cols << 16) | tile_height) ||
            source.base % static_cast<s32>(GOB_BYTES) != 0 || source.end <= source.begin ||
            ((source.begin | source.end) % WORD_BYTES) != 0 ||
            source.end > GOB_BYTES * MAX_COVERAGE_GOBS) {
            return 0;
        }
        const u32 gobs_end = (source.end + GOB_BYTES - 1) / GOB_BYTES;
        used_gobs = (std::max)(used_gobs, gobs_end);
        visited_gobs += gobs_end - source.begin / GOB_BYTES;
    }
    if (visited_gobs > MAX_COVERAGE_GOBS) {
        return 0;
    }

    std::array<u64, MAX_COVERAGE_GOBS> coverage;
    std::fill_n(coverage.begin(), used_gobs, 0);
    u32 removable = 0;
    for (size_t i = sources.size(); i-- > 0;) {
        const GatherPiece& source = sources[i];
        const u32 cols = source.extent & 0xFFFF;
        const u32 rows = source.extent >> 16;
        const u32 block_height = source.layout_bits & 7;
        const u32 columns_of_gobs = (cols + 7) / 8;
        const u32 gobs_in_block = 1u << block_height;
        const u32 gobs_end = (source.end + GOB_BYTES - 1) / GOB_BYTES;
        bool covered = true;
        for (u32 gob = source.begin / GOB_BYTES; gob < gobs_end; ++gob) {
            const u32 byte = gob * GOB_BYTES;
            const s64 relative_byte = static_cast<s64>(byte) - source.base;
            if (relative_byte < 0) {
                continue;
            }
            const u32 relative_gob = static_cast<u32>(relative_byte / GOB_BYTES);
            const u32 block = relative_gob >> block_height;
            const u32 row = block / columns_of_gobs;
            const u32 x = (block - row * columns_of_gobs) * 8;
            const u32 y = (row * gobs_in_block + (relative_gob & (gobs_in_block - 1))) * 8;
            if (y >= rows) {
                continue;
            }

            // Partial right and bottom edges contain padding that the shader never reads.
            const u32 width = (std::min)(cols - x, 8u);
            const u32 height = (std::min)(rows - y, 8u);
            const u32 first_word = ((std::max)(byte, source.begin) - byte) / WORD_BYTES;
            const u32 end_word =
                ((std::min)(byte + GOB_BYTES, source.end) - byte) / WORD_BYTES;
            const u64 window =
                (ALL_GOB_WORDS << first_word) & (ALL_GOB_WORDS >> (WORDS_PER_GOB - end_word));
            const u64 words = GOB_RECTANGLE_WORDS[height][width] & window;
            covered &= (words & ~coverage[gob]) == 0;
            coverage[gob] |= words;
        }
        // Always retain the newest job, including a batch whose clipped windows are all padding.
        if (covered && i + 1 != sources.size()) {
            removable |= 1u << i;
        }
    }
    return removable;
}

bool AliasTransferGpu::ImageGatherSupported(const Device& device) {
    constexpr u32 bindings_count = std::tuple_size_v<GatherImageViews>;
    if (!device.IsNvidia() || !device.IsStorageImageExtendedFormatsSupported() ||
        device.MaxPushDescriptors() < bindings_count ||
        !device.IsFormatSupported(VK_FORMAT_R32G32_UINT, VK_FORMAT_FEATURE_STORAGE_IMAGE_BIT,
                                  FormatType::Optimal)) {
        return false;
    }
    const auto limits = device.GetPhysical().GetProperties().limits;
    return limits.maxPerStageDescriptorStorageImages >= bindings_count &&
           limits.maxDescriptorSetStorageImages >= bindings_count;
}

AliasTransferGpu::AliasTransferGpu(const Device& device_) : device{device_} {
    // The shader addresses the scratch buffer with 32-bit offsets.
    max_scratch = (std::min<u64>)(device.GetMaxStorageBufferRange(), u64{1} << 30);
    const vk::Device& logical = device.GetLogical();
    const VkDescriptorSetLayoutBinding binding{
        .binding = 0,
        .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,
        .descriptorCount = 1,
        .stageFlags = VK_SHADER_STAGE_COMPUTE_BIT,
        .pImmutableSamplers = nullptr,
    };
    const VkPushConstantRange push_range{
        .stageFlags = VK_SHADER_STAGE_COMPUTE_BIT,
        .offset = 0,
        .size = sizeof(GatherConstants),
    };
    const auto create_layouts = [&](std::span<const VkDescriptorSetLayoutBinding> bindings,
                                    vk::DescriptorSetLayout& set, vk::PipelineLayout& layout) {
        set = logical.CreateDescriptorSetLayout({
            .sType = VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO,
            .pNext = nullptr,
            .flags = VK_DESCRIPTOR_SET_LAYOUT_CREATE_PUSH_DESCRIPTOR_BIT_KHR,
            .bindingCount = static_cast<u32>(bindings.size()),
            .pBindings = bindings.data(),
        });
        layout = logical.CreatePipelineLayout({
            .sType = VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO,
            .pNext = nullptr,
            .flags = 0,
            .setLayoutCount = 1,
            .pSetLayouts = set.address(),
            .pushConstantRangeCount = 1,
            .pPushConstantRanges = &push_range,
        });
    };
    create_layouts({&binding, 1}, set_layout, pipeline_layout);
    pipeline = CreateAliasPipeline(logical, *pipeline_layout, NVN_ALIAS_TRANSFER_COMP_SPV);
    const auto optional_kernel = [&](const char* option, std::span<const u32> code) {
        const char* value = std::getenv(option);
        if (!value || std::strcmp(value, "1") != 0) {
            return vk::Pipeline{};
        }
        try {
            return CreateAliasPipeline(logical, *pipeline_layout, code);
        } catch (const std::exception& exception) {
            LOG_WARNING(Render_Vulkan, "[nvn] could not enable {}: {}", option, exception.what());
            return vk::Pipeline{};
        }
    };
    texel_words_pipeline = optional_kernel("EDEN_NX2_NVN_ATTACHMENT_ALIAS_WORDS",
                                           NVN_ALIAS_TRANSFER_WORDS_COMP_SPV);
    word_gather_pipeline = optional_kernel("EDEN_NX2_NVN_ATTACHMENT_ALIAS_GATHER_WORDS",
                                           NVN_ALIAS_GATHER_WORDS_COMP_SPV);
    const char* image_option = std::getenv("EDEN_NX2_NVN_ATTACHMENT_ALIAS_IMAGE_WORDS");
    if (image_option && std::strcmp(image_option, "1") == 0 && word_gather_pipeline &&
        ImageGatherSupported(device)) {
        constexpr u32 bindings_count = std::tuple_size_v<GatherImageViews>;
        std::array<VkDescriptorSetLayoutBinding, bindings_count> image_bindings{};
        for (u32 i = 0; i < bindings_count; ++i) {
            image_bindings[i] = {i, VK_DESCRIPTOR_TYPE_STORAGE_IMAGE, 1,
                                 VK_SHADER_STAGE_COMPUTE_BIT, nullptr};
        }
        try {
            create_layouts(image_bindings, image_gather_set_layout, image_gather_layout);
            image_gather_pipeline =
                CreateAliasPipeline(logical, *image_gather_layout, NVN_ALIAS_GATHER_IMAGES_COMP_SPV);
        } catch (const std::exception& exception) {
            LOG_WARNING(Render_Vulkan, "[nvn] could not enable alias integer image views: {}",
                        exception.what());
        }
    }
    const char* mixed_option = std::getenv("EDEN_NX2_NVN_ATTACHMENT_ALIAS_IMAGE_MIXED");
    if (image_gather_pipeline && device.IsNvidia() && mixed_option &&
        std::strcmp(mixed_option, "1") == 0 &&
        device.IsFormatSupported(VK_FORMAT_R32_UINT, VK_FORMAT_FEATURE_STORAGE_IMAGE_BIT,
                                 FormatType::Optimal)) {
        try {
            mixed_image_gather_pipeline = CreateAliasPipeline(
                logical, *image_gather_layout, NVN_ALIAS_GATHER_MIXED_IMAGES_COMP_SPV);
        } catch (const std::exception& exception) {
            LOG_WARNING(Render_Vulkan, "[nvn] could not enable mixed-format alias image views: {}",
                        exception.what());
        }
    }
}

AliasTransferGpu::~AliasTransferGpu() = default;

void AliasTransferGpu::Begin(vk::CommandBuffer cmd, VkBuffer scratch, u64 size,
                             Kernel kernel) const {
    const VkDescriptorBufferInfo buffer_info{
        .buffer = scratch,
        .offset = 0,
        .range = (std::min)(size, max_scratch),
    };
    const VkWriteDescriptorSet write{
        .sType = VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
        .pNext = nullptr,
        .dstSet = VK_NULL_HANDLE,
        .dstBinding = 0,
        .dstArrayElement = 0,
        .descriptorCount = 1,
        .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,
        .pImageInfo = nullptr,
        .pBufferInfo = &buffer_info,
        .pTexelBufferView = nullptr,
    };
    switch (kernel) {
    case Kernel::Bytes:
        cmd.BindPipeline(VK_PIPELINE_BIND_POINT_COMPUTE, *pipeline);
        break;
    case Kernel::TexelWords:
        cmd.BindPipeline(VK_PIPELINE_BIND_POINT_COMPUTE, *texel_words_pipeline);
        break;
    case Kernel::WordGather:
        cmd.BindPipeline(VK_PIPELINE_BIND_POINT_COMPUTE, *word_gather_pipeline);
        break;
    }
    cmd.PushDescriptorSetKHR(VK_PIPELINE_BIND_POINT_COMPUTE, *pipeline_layout, 0, write);
}

void AliasTransferGpu::Dispatch(vk::CommandBuffer cmd, Mode mode, u32 window_offset,
                                u32 window_size, const Piece& piece) const {
    const PushConstants constants{
        .mode = static_cast<u32>(mode),
        .tight_offset = piece.tight_offset,
        .window_offset = window_offset,
        .window_size = window_size,
        .piece_base = piece.piece_base,
        .cols = piece.cols,
        .rows = piece.rows,
        .slices = piece.slices,
        .bytes_per_texel = piece.bytes_per_texel,
        .tile_height = piece.tile_height,
        .tile_depth = piece.tile_depth,
        .pitch = piece.pitch,
    };
    cmd.PushConstants(*pipeline_layout, VK_SHADER_STAGE_COMPUTE_BIT, constants);
    DispatchAliasGrid(cmd, static_cast<u64>(piece.cols) * piece.rows * piece.slices);
}

void AliasTransferGpu::GatherWords(vk::CommandBuffer cmd, const GatherConstants& constants) const {
    cmd.PushConstants(*pipeline_layout, VK_SHADER_STAGE_COMPUTE_BIT, constants);
    DispatchGatherGrid(cmd, constants);
}

void AliasTransferGpu::GatherImages(vk::CommandBuffer cmd, const GatherConstants& constants,
                                    const GatherImageViews& views, bool mixed_words) const {
    std::array<VkDescriptorImageInfo, std::tuple_size_v<GatherImageViews>> images;
    std::array<VkWriteDescriptorSet, std::tuple_size_v<GatherImageViews>> writes;
    const u32 binding_count = mixed_words ? 2 : static_cast<u32>(views.size());
    for (u32 i = 0; i < binding_count; ++i) {
        images[i] = {.imageView = views[i], .imageLayout = VK_IMAGE_LAYOUT_GENERAL};
        writes[i] = {
            .sType = VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
            .dstBinding = i,
            .descriptorCount = 1,
            .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_IMAGE,
            .pImageInfo = &images[i],
        };
    }
    cmd.BindPipeline(VK_PIPELINE_BIND_POINT_COMPUTE,
                     mixed_words ? *mixed_image_gather_pipeline : *image_gather_pipeline);
    cmd.PushDescriptorSetKHR(VK_PIPELINE_BIND_POINT_COMPUTE, *image_gather_layout, 0,
                             vk::Span<VkWriteDescriptorSet>{writes.data(), binding_count});
    cmd.PushConstants(*image_gather_layout, VK_SHADER_STAGE_COMPUTE_BIT, constants);
    DispatchGatherGrid(cmd, constants);
}

} // namespace Vulkan::Nvn
