// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <filesystem>
#include <span>
#include <string>
#include <vector>

#include "core/cloud/host.h"
#include "core/cloud/manifest.h"

namespace Core::Cloud {

/// saves/<title_id>/manifest.json as it was found on the host.
struct CloudManifest {
    bool exists{};
    Manifest manifest{};
    /// Revision of manifest.json, for a compare-and-swap write. Empty when the host has none.
    std::optional<std::string> revision{};
};

enum class Decision {
    UpToDate,
    Pull,     ///< Only the cloud changed: take it.
    Push,     ///< Only the local save changed: send it.
    Conflict, ///< Both changed, or the local save never met this profile.
};

struct SyncPlan {
    Decision decision{Decision::UpToDate};
    CloudManifest cloud{};
    std::vector<ManifestFile> local{};
    std::string reason{};
};

/// Reads the manifest of one title. NotFound is not an error: `out.exists` stays false.
Status ReadCloudManifest(const Host& cloud, u64 title_id, CloudManifest& out);

/// Lists the save folder as the cloud would see it. Emulator bookkeeping files are skipped, and
/// every file is hashed.
Status ListLocalFiles(const Host& local, std::vector<ManifestFile>& out);

[[nodiscard]] bool SameFiles(std::span<const ManifestFile> left,
                             std::span<const ManifestFile> right);

/// The whole decision, kept away from the network so it can be tested and explained to the user.
/// `state` is null on a PC that never synced this title.
[[nodiscard]] Decision Decide(const CloudManifest& cloud, const SyncState* state,
                              std::span<const ManifestFile> local, std::string& reason);

struct PushOptions {
    std::string device_id{};
    s64 last_played_utc{};
    /// Old manifests kept per title. Their blobs are left alone by this version.
    size_t keep_versions{5};
};

/// Verifies and installs every file of `manifest`, then removes local files it does not list.
Status Pull(const Host& cloud, Host& local, const Manifest& manifest);

/// Uploads the blobs the cloud lacks, archives the previous manifest, and writes the new
/// manifest last. A host without preconditions can lose the race here; the caller must have a
/// lock or accept that.
Status Push(Host& cloud, Host& local, u64 title_id, const CloudManifest& current,
            std::span<const ManifestFile> local_files, const PushOptions& options,
            Manifest& written);

/// Copies the local save folder aside before a conflict resolution destroys anything.
Status BackupLocal(const Host& local, const std::filesystem::path& destination);

[[nodiscard]] std::string ManifestPath(u64 title_id);
[[nodiscard]] std::string BlobPath(std::string_view sha256);
[[nodiscard]] std::string VersionManifestPath(u64 title_id, u64 version);

} // namespace Core::Cloud
