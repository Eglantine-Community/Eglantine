// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <filesystem>
#include <optional>
#include <string>
#include <string_view>
#include <vector>

#include "core/cloud/manifest.h"
#include "core/cloud/provider.h"

namespace Core::Cloud {

/// A cloud folder this PC is linked to, as remembered locally. Nothing here is secret: the
/// folder holds the profile, and the host login (when there is one) is kept outside it.
struct CloudProfileLink {
    std::string profile_id{};
    std::string name{};
    /// Local folder for Folder links; the provider path for the others.
    std::filesystem::path root{};
    std::string account_uuid{};
    bool shared{};
    /// Where the profile lives, and how to reach it.
    ProviderConfig provider{};
};

/// A plain backup location: this PC's own saves, no shared profile and no lock.
struct CloudBackup {
    std::string id{};
    std::string name{};
    ProviderConfig provider{};
    /// Copy this PC's saves here whenever a game closes. Off until the user asks for it.
    bool auto_backup{false};
};

struct CloudConfig {
    /// Made once per install; the lock uses it, never the nickname.
    std::string device_id{};
    std::vector<CloudProfileLink> profiles{};
    std::vector<CloudBackup> backups{};
};

/// 32 random lowercase hex digits.
[[nodiscard]] std::string NewId();

[[nodiscard]] CloudConfig LoadCloudConfig(const std::filesystem::path& path);
[[nodiscard]] bool SaveCloudConfig(const std::filesystem::path& path, const CloudConfig& config);

[[nodiscard]] std::string PathToUtf8(const std::filesystem::path& path);
[[nodiscard]] std::filesystem::path PathFromUtf8(std::string_view text);

} // namespace Core::Cloud
