// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>

#include "common/common_types.h"

namespace Core::Cloud {

/// Why a host call failed. Only Network is worth retrying as-is.
enum class Error {
    None,
    Unsupported,        ///< This host cannot do this at all.
    NotFound,
    PreconditionFailed, ///< The remote changed since the caller last looked.
    Auth,
    Network,
    Io,
    Protocol, ///< The host answered, but not with something we understand.
};

const char* ToString(Error error);

/// Outcome of a host call. Truthy when nothing went wrong.
struct Status {
    Error error{Error::None};
    std::string message{};

    [[nodiscard]] static Status Ok();
    [[nodiscard]] static Status Fail(Error error, std::string message = {});

    [[nodiscard]] explicit operator bool() const noexcept {
        return error == Error::None;
    }
};

/// One remote file or folder. Paths are always relative to the host root.
struct Entry {
    std::string path{};
    bool is_dir{};
    u64 size{};
    /// A timestamp the *host* generated, in Unix seconds. Only set when the host really supplies
    /// one; never the writing machine's own clock, which is what the plan forbids trusting.
    std::optional<s64> host_time{};
    /// Opaque revision for Precondition::Match. A content hash where the host has no ETag.
    std::optional<std::string> revision{};
};

struct Precondition {
    enum class Kind {
        Any,    ///< Overwrite whatever is there.
        Absent, ///< Only create; fail if anything already exists.
        Match,  ///< Only replace the exact revision in `revision`.
    };

    Kind kind{Kind::Any};
    std::string revision{};
};

/// Storage backend the sync engine talks to. Implementations do network or process work and may
/// block for seconds; callers must not run them on the emulation thread.
class Host {
public:
    virtual ~Host() = default;

    virtual std::string Name() const = 0;

    /// True only when Upload can honour Absent and Match as one atomic operation. When false, the
    /// lock falls back to the per-device claim files.
    virtual bool SupportsPreconditions() const noexcept {
        return false;
    }

    /// The host's own clock, when it has one that did not come from the machine writing the file.
    virtual std::optional<s64> HostUtc() const {
        return std::nullopt;
    }

    virtual Status Stat(std::string_view path, Entry& out) const = 0;

    /// Lists everything under `prefix` (empty means the root), paths relative to the root.
    /// Revisions are not filled in: call Stat for the ones that matter.
    virtual Status List(std::string_view prefix, std::vector<Entry>& out) const = 0;

    virtual Status Download(std::string_view path, std::vector<u8>& out,
                            Entry* meta = nullptr) const = 0;

    virtual Status Upload(std::string_view path, std::span<const u8> data,
                          const Precondition& precondition = {}, Entry* out = nullptr) = 0;

    virtual Status Delete(std::string_view path) = 0;
};

/// Remote paths are relative and '/'-separated, with no empty, "." or ".." segments and nothing
/// that would escape the save folder or collide on Windows. Every backend rejects anything else,
/// because manifests can come from another person's machine.
[[nodiscard]] bool IsValidPath(std::string_view path);

[[nodiscard]] std::string JoinPath(std::string_view prefix, std::string_view name);

} // namespace Core::Cloud
