// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include "video_core/vulkan_common/vulkan_wrapper.h"

namespace Vulkan {

class DeviceAddressBindings;
[[nodiscard]] bool FaultDiagnosticsRequested() noexcept;
vk::DebugUtilsMessenger CreateDebugUtilsCallback(const vk::Instance& instance);
vk::DebugUtilsMessenger CreateAddressBindingCallback(VkInstance instance,
                                                    const vk::InstanceDispatch& dispatch,
                                                    DeviceAddressBindings& bindings);

} // namespace Vulkan
