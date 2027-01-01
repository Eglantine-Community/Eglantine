// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <vector>

#include "common/common_types.h"
#include "video_core/vulkan_common/vulkan_wrapper.h"

namespace Vulkan {
class Device;
}

namespace Vulkan::Nvn {

inline constexpr u32 MESH_TASKS_1D_COMMAND_SIZE = 8;
inline constexpr u32 MESH_TASKS_3D_COMMAND_SIZE = 12;
inline constexpr VkSubpassDependency MESH_CONVERT_DEPENDENCY{
    .srcSubpass = 0,
    .dstSubpass = 0,
    .srcStageMask = VK_PIPELINE_STAGE_VERTEX_SHADER_BIT,
    .dstStageMask = VK_PIPELINE_STAGE_DRAW_INDIRECT_BIT | VK_PIPELINE_STAGE_TASK_SHADER_BIT_EXT |
                    VK_PIPELINE_STAGE_MESH_SHADER_BIT_EXT,
    .srcAccessMask = VK_ACCESS_SHADER_WRITE_BIT,
    .dstAccessMask = VK_ACCESS_INDIRECT_COMMAND_READ_BIT | VK_ACCESS_SHADER_READ_BIT |
                     VK_ACCESS_UNIFORM_READ_BIT,
    .dependencyFlags = 0,
};

class MeshIndirectGpu {
public:
    [[nodiscard]] static bool Supported(const Device& device);

    explicit MeshIndirectGpu(const Device& device);
    ~MeshIndirectGpu();

    void Convert(vk::CommandBuffer cmd, VkBuffer source, u64 source_offset, u32 stride, u32 draws,
                 u32 dimensions, u32 max_groups, VkBuffer destination, u64 destination_offset,
                 VkBuffer parameters, u64 parameters_offset) const;

    bool RecordGraphicsConvert(vk::CommandBuffer cmd, VkRenderPass render_pass, u32 colors,
                               VkSampleCountFlagBits samples, VkBuffer source, u64 source_offset,
                               u32 stride, u32 draws, u32 dimensions, u32 max_groups,
                               VkBuffer destination, u64 destination_offset, VkBuffer parameters,
                               u64 parameters_offset);

private:
    struct GraphicsPipeline {
        VkRenderPass render_pass;
        u32 colors;
        VkSampleCountFlagBits samples;
        vk::Pipeline pipeline;
    };

    VkPipeline GraphicsPipelineFor(VkRenderPass render_pass, u32 colors, VkSampleCountFlagBits samples);

    const Device& device;
    vk::DescriptorSetLayout set_layout;
    vk::PipelineLayout pipeline_layout;
    vk::ShaderModule module;
    vk::Pipeline pipeline;
    vk::DescriptorSetLayout graphics_set_layout;
    vk::PipelineLayout graphics_pipeline_layout;
    vk::ShaderModule vertex_module;
    std::vector<GraphicsPipeline> graphics_pipelines;
};

}
