// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include "video_core/vulkan_common/vulkan_wrapper.h"

namespace Vulkan {

vk::DebugUtilsMessenger CreateDebugUtilsCallback(const vk::Instance& instance,
                                                const vk::InstanceDispatch& dispatch,
                                                bool enable_validation);

#ifdef VK_EXT_device_address_binding_report
bool DeviceAddressBindingTraceRequested();
bool DeviceAddressBindingTraceEnabled();
void MarkDeviceAddressBindingFault();
void RecordDeviceAddressImage(VkImage image, const VkImageCreateInfo& info, const char* kind);
#endif

} // namespace Vulkan
