// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <filesystem>
#include <string>

#include "core/cloud/host.h"

namespace Core::Cloud {

struct RcloneConfig {
    /// rclone's name for the folder, e.g. "dropbox:eglantine/chaos". A local path works too.
    std::string remote{};
    std::filesystem::path executable{"rclone"};
    /// Empty means rclone's own default config (its tokens live there, not in the save folder).
    std::filesystem::path config_file{};
};

/// rclone as a child process. Covers Dropbox, Drive, OneDrive, SFTP and the rest without the
/// emulator knowing their APIs.
///
/// Two honest limitations:
/// - It cannot create-or-fail atomically, so it never claims the atomic lock; the per-device
///   claim files are used instead.
/// - It cannot tell us whether a remote timestamp came from the server or from the machine that
///   uploaded the file, so this host reports no trusted time.
///
/// Every call blocks for as long as a process takes; run it on the sync worker, never the
/// emulation thread.
class RcloneHost final : public Host {
public:
    explicit RcloneHost(RcloneConfig config);

    std::string Name() const override;

    Status Stat(std::string_view path, Entry& out) const override;
    Status List(std::string_view prefix, std::vector<Entry>& out) const override;
    Status Download(std::string_view path, std::vector<u8>& out,
                    Entry* meta = nullptr) const override;
    Status Upload(std::string_view path, std::span<const u8> data,
                  const Precondition& precondition = {}, Entry* out = nullptr) override;
    Status Delete(std::string_view path) override;

private:
    Status RunCommand(const std::vector<std::string>& arguments, std::string& output) const;
    [[nodiscard]] std::string RemotePath(std::string_view path) const;

    RcloneConfig config;
};

} // namespace Core::Cloud
