// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include "shader_recompiler/bindless_table.h"
#include "video_core/vulkan_common/vulkan_device.h"
#include "video_core/vulkan_common/vulkan_wrapper.h"

namespace Vulkan::Nvn {

enum class BindlessRead {
    Ready,
    Deferred,
    LayoutOnly,
    Contents,
};

[[nodiscard]] constexpr BindlessRead PlanBindlessRead(bool layout_matches, bool force_upload,
                                                      bool newer_twin, bool bound_target) {
    const bool needs_contents = force_upload || newer_twin;
    if (layout_matches && !needs_contents) {
        return BindlessRead::Ready;
    }
    if (bound_target) {
        return BindlessRead::Deferred;
    }
    return needs_contents ? BindlessRead::Contents : BindlessRead::LayoutOnly;
}

[[nodiscard]] vk::DescriptorSetLayout MakeBindlessSetLayout(const Device& device);

[[nodiscard]] VkImageViewType BindlessViewType(Shader::TextureType type);

}
