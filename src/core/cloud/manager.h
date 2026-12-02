// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <filesystem>
#include <optional>
#include <string>
#include <string_view>

#include "core/cloud/config.h"
#include "core/cloud/host.h"
#include "core/cloud/manifest.h"

namespace Core::Cloud {

/// Remembers which cloud folders this PC is linked to, and reads the profile inside one.
///
/// Storage and network work stays out of here: the manager only touches the local config file and
/// the profile file inside the chosen folder, both of which are cheap enough for the UI thread.
class Manager {
public:
    explicit Manager(std::filesystem::path config_path);

    /// Loads the links, and makes a device id the first time.
    Status Load();

    [[nodiscard]] const CloudConfig& Config() const {
        return config;
    }
    [[nodiscard]] const std::string& DeviceId() const {
        return config.device_id;
    }

    /// Reads `<root>/profile.json`. NotFound means the folder is not a cloud folder yet.
    Status ReadProfileAt(const std::filesystem::path& root, Profile& out) const;

    /// The same over any host, at `base` inside it.
    Status ReadProfileAt(Host& host, std::string_view base, Profile& out) const;

    /// Links an existing folder, or creates a new profile in it when `create` is set.
    /// `account_uuid` is only used when creating, so the caller can show the ID before it is
    /// written. `out` carries the account UUID the caller should use for the local account.
    Status AddProfile(const std::filesystem::path& root, bool create, std::string_view name,
                      CloudProfileLink& out, std::string_view account_uuid = {},
                      const ProviderConfig& provider = {});

    /// Links (or creates) the profile on any host. `provider` describes where it lives.
    Status AddProfile(Host& host, std::string_view base, bool create, std::string_view name,
                      CloudProfileLink& out, std::string_view account_uuid = {},
                      const ProviderConfig& provider = {});

    /// Links a provider that the sync engine cannot reach yet. The identity is made locally; the
    /// remote profile is created once the backend exists.
    Status AddProviderLink(const ProviderConfig& provider, std::string_view name,
                           CloudProfileLink& out, std::string_view account_uuid = {});

    /// Forgets the link. The folder, its profile and the saves are left alone.
    Status RemoveProfile(std::string_view profile_id);

    [[nodiscard]] std::optional<CloudProfileLink> Find(std::string_view profile_id) const;

    /// Plain backups of this PC's own saves: no shared profile, no lock.
    Status AddBackup(const ProviderConfig& provider, std::string_view name, CloudBackup& out);
    Status RemoveBackup(std::string_view id);
    Status UpdateBackup(std::string_view id, const ProviderConfig& provider, bool auto_backup);
    [[nodiscard]] std::optional<CloudBackup> FindBackup(std::string_view id) const;
    [[nodiscard]] const std::vector<CloudBackup>& Backups() const {
        return config.backups;
    }
    [[nodiscard]] std::optional<CloudProfileLink> FindByAccount(std::string_view account_uuid) const;

private:
    Status Save();

    std::filesystem::path config_path;
    CloudConfig config;
};

} // namespace Core::Cloud
