// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <cstddef>
#include <cstdlib>
#include <cstring>

#include "common/logging.h"
#include "video_core/vulkan_common/vulkan_device.h"

namespace Vulkan::Nvn {

struct TexturePushDescriptors {
    VkDescriptorBufferInfo buffer;
    VkDescriptorImageInfo image;

    static vk::DescriptorUpdateTemplate CreateTemplate(const Device& device,
                                                       VkPipelineLayout layout, u32 buffer_binding,
                                                       u32 image_binding) {
        static const bool enabled = [] {
            const char* value = std::getenv("EDEN_NX2_NVN_TEXTURE_PUSH_TEMPLATES");
            return value && std::strcmp(value, "1") == 0;
        }();
        if (!enabled || !device.GetDispatchLoader().vkCmdPushDescriptorSetWithTemplateKHR) {
            return {};
        }
        const std::array<VkDescriptorUpdateTemplateEntry, 2> entries{{
            {
                .dstBinding = buffer_binding,
                .descriptorCount = 1,
                .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,
                .offset = offsetof(TexturePushDescriptors, buffer),
            },
            {
                .dstBinding = image_binding,
                .descriptorCount = 1,
                .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_IMAGE,
                .offset = offsetof(TexturePushDescriptors, image),
            },
        }};
        try {
            auto update = device.GetLogical().CreateDescriptorUpdateTemplate({
                .sType = VK_STRUCTURE_TYPE_DESCRIPTOR_UPDATE_TEMPLATE_CREATE_INFO,
                .descriptorUpdateEntryCount = static_cast<u32>(entries.size()),
                .pDescriptorUpdateEntries = entries.data(),
                .templateType = VK_DESCRIPTOR_UPDATE_TEMPLATE_TYPE_PUSH_DESCRIPTORS_KHR,
                .pipelineBindPoint = VK_PIPELINE_BIND_POINT_COMPUTE,
                .pipelineLayout = layout,
                .set = 0,
            });
            LOG_INFO(Render_Vulkan, "[nvn] texture push descriptor template ready (buffer binding {})",
                     buffer_binding);
            return update;
        } catch (const vk::Exception& error) {
            if (error.GetResult() == VK_ERROR_DEVICE_LOST) {
                throw;
            }
            return {};
        }
    }

    void Push(vk::CommandBuffer cmd, VkPipelineLayout layout, VkDescriptorUpdateTemplate update,
              u32 buffer_binding, u32 image_binding) const {
        if (update) {
            cmd.PushDescriptorSetWithTemplateKHR(update, layout, 0, this);
            return;
        }
        const std::array<VkWriteDescriptorSet, 2> writes{{
            {
                .sType = VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
                .dstBinding = buffer_binding,
                .descriptorCount = 1,
                .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER,
                .pBufferInfo = &buffer,
            },
            {
                .sType = VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET,
                .dstBinding = image_binding,
                .descriptorCount = 1,
                .descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_IMAGE,
                .pImageInfo = &image,
            },
        }};
        cmd.PushDescriptorSetKHR(VK_PIPELINE_BIND_POINT_COMPUTE, layout, 0, writes);
    }
};

} // namespace Vulkan::Nvn
