// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <optional>
#include <string>
#include <string_view>

#include "common/common_types.h"

namespace Core::Cloud {

/// Where a profile lives. Everything except Folder needs a network backend.
enum class ProviderKind {
    Folder,
    Rclone,
    Ftp,
    Sftp,
    Webdav,
    Smb,
};

/// How the provider authenticates. Not every kind uses every mode.
enum class ProviderAuth {
    Password,
    PublicKey,
    Guest,
    Anonymous,
    None,
};

struct ProviderConfig {
    ProviderKind kind{ProviderKind::Folder};
    /// A label for this connection, shown next to the profile.
    std::string name{};
    /// Host name or full URL, without the path.
    std::string url{};
    /// Zero means the provider's default port.
    u16 port{};
    /// Folder path, rclone remote, or SMB share.
    std::string path{};
    ProviderAuth auth{ProviderAuth::Password};
    std::string username{};
    std::string password{};
    /// SMB domain or workgroup.
    std::string domain{};
    /// PEM/OpenSSH private key text for SFTP.
    std::string private_key{};
    std::string key_passphrase{};
    /// Accept a WebDAV certificate that does not validate.
    bool allow_insecure{};

    [[nodiscard]] bool IsLocal() const {
        return kind == ProviderKind::Folder;
    }
    [[nodiscard]] u16 EffectivePort() const;
};

[[nodiscard]] const char* ToString(ProviderKind kind);
[[nodiscard]] const char* ToString(ProviderAuth auth);
[[nodiscard]] std::optional<ProviderKind> ParseProviderKind(std::string_view text);
[[nodiscard]] std::optional<ProviderAuth> ParseProviderAuth(std::string_view text);
[[nodiscard]] const char* ProviderDisplayName(ProviderKind kind);
[[nodiscard]] u16 DefaultPort(ProviderKind kind);

} // namespace Core::Cloud
