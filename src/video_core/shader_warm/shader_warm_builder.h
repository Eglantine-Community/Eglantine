// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Zortos
// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from https://github.com/zortos293/Lichii/pull/2331

#pragma once

#include <cstddef>
#include <filesystem>
#include <functional>
#include <optional>
#include <stop_token>
#include <string>
#include <unordered_set>

#include "common/common_types.h"
#include "common/settings_enums.h"

namespace Core {
class System;
}

namespace VideoCommon::ShaderWarm {

std::filesystem::path ComputeWarmPath(u64 title_id);

std::filesystem::path WarmMarkerPath(const std::filesystem::path& warm_file);

std::filesystem::path WarmCountPath(const std::filesystem::path& warm_file);

u64 ReadWarmCount(const std::filesystem::path& warm_file);

struct WarmStamp {
    u64 size{};
    u64 content_hash{};
    u64 entries{};
    u32 driver{};
    u32 device_id{};
    u32 cache_version{};
    u64 variant{};

    [[nodiscard]] bool Matches(const WarmStamp& other) const noexcept {
        return size == other.size && content_hash == other.content_hash &&
               driver == other.driver && device_id == other.device_id &&
               cache_version == other.cache_version && variant == other.variant;
    }
};

std::optional<WarmStamp> CurrentWarmStamp(const std::filesystem::path& warm_file, u64 entries,
                                          u32 driver, u32 device_id, u32 cache_version,
                                          u64 variant = 0);

std::optional<WarmStamp> ReadWarmMarker(const std::filesystem::path& warm_file);

bool WriteWarmMarker(const std::filesystem::path& warm_file, const WarmStamp& stamp);

void DropStaleWarmMarker(const std::filesystem::path& warm_file,
                         const std::filesystem::path& new_file);

std::filesystem::path WarmProgressPath(const std::filesystem::path& warm_file);

std::unordered_set<u64> ReadWarmProgress(const std::filesystem::path& warm_file,
                                         const WarmStamp& current);

bool WriteWarmProgress(const std::filesystem::path& warm_file, const WarmStamp& stamp,
                       const std::unordered_set<u64>& built);

std::filesystem::path WarmRequestPath(const std::filesystem::path& warm_file);

bool WarmRequested(const std::filesystem::path& warm_file);

bool SetWarmRequested(const std::filesystem::path& warm_file, bool requested);

bool WarmPending(u64 title_id);

[[nodiscard]] constexpr bool PrecacheBeforeStart(Settings::PrecacheShaders mode, bool asked,
                                                 bool requested = false) {
    return requested || mode == Settings::PrecacheShaders::Always ||
           (mode == Settings::PrecacheShaders::Ask && asked);
}

void RequestWarmBeforeStart(bool before_start);
bool TakeWarmBeforeStart();
void RequestSkipWarm();
bool TakeSkipWarm();

bool HasWarmFile(u64 title_id);

bool DeleteWarmFiles(u64 title_id, std::string* error = nullptr);

struct Progress {
    std::string stage;
    size_t done{};
    size_t total{};
    double fraction{};
    size_t programs{};
};

struct Result {
    bool ok{};
    std::string error;
    size_t archives{};
    size_t packs{};
    size_t compute_programs{};
    size_t skipped{};
};

std::optional<std::string> WarmFilesStale(const std::filesystem::path& warm_file);

bool RefreshWarmFiles(Core::System& system, u64 title_id, std::stop_token stop);

Result BuildWarmFiles(Core::System& system, const std::filesystem::path& game_path, u64 title_id,
                      const std::function<void(const Progress&)>& progress,
                      std::stop_token stop);

struct BuildOptions {
    std::filesystem::path output_dir;
    size_t threads{};
};

Result BuildWarmFilesWith(Core::System& system, const std::filesystem::path& game_path,
                          u64 title_id, const BuildOptions& options,
                          const std::function<void(const Progress&)>& progress,
                          std::stop_token stop);

}
