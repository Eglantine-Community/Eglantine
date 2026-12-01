// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <filesystem>
#include <optional>
#include <span>
#include <vector>

#include "common/common_types.h"

namespace Core::Cloud {

/// The shared profile's picture, kept in the folder so every PC that joins gets it.
constexpr std::string_view ProfileAvatarFileName = "avatar.jpg";

[[nodiscard]] std::optional<std::vector<u8>> LoadProfileAvatar(
    const std::filesystem::path& profile_root);

[[nodiscard]] bool SaveProfileAvatar(const std::filesystem::path& profile_root,
                                     std::span<const u8> jpeg_data);

} // namespace Core::Cloud
