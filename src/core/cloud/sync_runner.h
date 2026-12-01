// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <filesystem>
#include <functional>
#include <string>

#include "core/cloud/host.h"
#include "core/cloud/manifest.h"
#include "core/cloud/sync_engine.h"

namespace Core::Cloud {

enum class ConflictChoice {
    KeepLocal,
    KeepCloud,
    KeepBoth,
};

/// Asked when both sides changed. Returns what to do; the local save is always kept aside first.
using ConflictPrompt = std::function<ConflictChoice(const Manifest& cloud, const std::string& reason)>;

struct SyncTarget {
    Host* host{};
    std::string profile_id;
    u64 title_id{};
    std::filesystem::path local_dir;
    std::filesystem::path state_path;
    std::string device_id;
    s64 now_utc{};
    ConflictPrompt prompt;
    /// True when the player just finished a session: the local save is never replaced silently.
    bool closing{};
};

struct SyncResult {
    Decision decision{Decision::UpToDate};
    std::string message;
};

/// Pulls, pushes or asks, then records what this PC now matches. `backup_root` receives a copy of
/// the local save whenever the cloud side wins.
[[nodiscard]] Status RunSync(const SyncTarget& target, const std::filesystem::path& backup_root,
                             SyncResult& result);

} // namespace Core::Cloud
