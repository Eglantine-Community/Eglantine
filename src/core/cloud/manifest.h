// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <filesystem>
#include <optional>
#include <string>
#include <string_view>
#include <vector>

#include "common/common_types.h"

namespace Core::Cloud {

/// One file of a save, as the cloud sees it. `name` is relative to the save folder.
struct ManifestFile {
    std::string name{};
    std::string sha256{};
    u64 size{};
};

/// saves/<title_id>/manifest.json
struct Manifest {
    u64 version{};
    std::string last_writer_device_id{};
    /// Trusted UTC from the last writer. Zero when the writer had no trusted clock.
    s64 last_played_utc{};
    std::vector<ManifestFile> files{};

    [[nodiscard]] const ManifestFile* Find(std::string_view name) const;
};

/// profile.json, shared by everyone in the cloud folder.
struct Profile {
    std::string profile_id{};
    std::string name{};
    bool shared{};
    /// The Switch account the shared saves belong to, identical on every member's PC.
    std::string account_uuid{};
    /// Only this device may rewrite profile.json and the blacklist.
    std::string creator_device_id{};
    /// Zone name such as "Europe/Paris"; empty means use the PC's zone.
    std::string timezone{};
    /// Title IDs the creator keeps out of the shared saves.
    std::vector<std::string> blacklist{};
};

/// What this PC last synced for one title.
struct SyncState {
    std::string profile_id{};
    u64 title_id{};
    u64 cloud_version{};
    std::vector<ManifestFile> files{};
};

[[nodiscard]] std::string SerializeManifest(const Manifest& manifest);
[[nodiscard]] std::optional<Manifest> ParseManifest(std::string_view text, std::string& error);
[[nodiscard]] std::optional<Manifest> LoadManifest(const std::filesystem::path& path,
                                                   std::string& error);

[[nodiscard]] std::string SerializeProfile(const Profile& profile);
[[nodiscard]] std::optional<Profile> ParseProfile(std::string_view text, std::string& error);

[[nodiscard]] std::string SerializeState(const SyncState& state);
[[nodiscard]] std::optional<SyncState> ParseState(std::string_view text, std::string& error);
[[nodiscard]] std::optional<SyncState> LoadState(const std::filesystem::path& path,
                                                 std::string& error);
[[nodiscard]] bool SaveState(const std::filesystem::path& path, const SyncState& state);

/// Title IDs are 16 uppercase hex digits everywhere: folder names, manifests, blacklist entries.
[[nodiscard]] std::string FormatTitleId(u64 title_id);
[[nodiscard]] std::optional<u64> ParseTitleIdString(std::string_view text);

[[nodiscard]] bool IsBlacklisted(const Profile& profile, u64 title_id);

} // namespace Core::Cloud
