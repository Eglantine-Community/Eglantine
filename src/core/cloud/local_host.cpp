// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "core/cloud/local_host.h"

#include <algorithm>
#include <atomic>
#include <cstdio>
#include <system_error>
#include <vector>
#ifdef _WIN32
#include <windows.h>
#else
#include <cstdio>
#endif

#include "core/cloud/hashing.h"

namespace Core::Cloud {

namespace fs = std::filesystem;

namespace {

/// Uploads land in a sibling file first so a reader never sees half a save.
constexpr std::string_view TempSuffix = ".eglantine-tmp";
constexpr u64 MaxReadSize = 4ULL * 1024 * 1024 * 1024;

std::atomic<u64> temp_counter{0};

[[nodiscard]] bool IsTempName(std::string_view name) {
    return name.size() > TempSuffix.size() &&
           name.substr(name.size() - TempSuffix.size()) == TempSuffix;
}

[[nodiscard]] fs::path TempPathFor(const fs::path& target) {
    const std::string suffix =
        std::to_string(static_cast<unsigned long long>(temp_counter.fetch_add(1)));
    return target.parent_path() / (target.filename().string() + "." + suffix + std::string{TempSuffix});
}

#ifdef _WIN32
[[nodiscard]] FILE* OpenBinary(const fs::path& path, const wchar_t* mode) {
    return _wfopen(path.c_str(), mode);
}
#else
[[nodiscard]] FILE* OpenBinary(const fs::path& path, const char* mode) {
    return std::fopen(path.c_str(), mode);
}
#endif

Status WriteExclusive(const fs::path& path, std::span<const u8> data) {
#ifdef _WIN32
    FILE* file = OpenBinary(path, L"wbx");
#else
    FILE* file = OpenBinary(path, "wbx");
#endif
    if (file == nullptr) {
        return Status::Fail(Error::PreconditionFailed, "already exists");
    }
    const size_t written = data.empty() ? 0 : std::fwrite(data.data(), 1, data.size(), file);
    std::fclose(file);
    if (written != data.size()) {
        std::error_code ignored;
        fs::remove(path, ignored);
        return Status::Fail(Error::Io, "short write");
    }
    return Status::Ok();
}

Status WriteAtomic(const fs::path& target, std::span<const u8> data) {
    const fs::path temp = TempPathFor(target);
    FILE* file = OpenBinary(temp, "wb");
    if (file == nullptr) {
        return Status::Fail(Error::Io, "cannot create " + temp.string());
    }
    const size_t written = data.empty() ? 0 : std::fwrite(data.data(), 1, data.size(), file);
    std::fclose(file);

    if (written != data.size()) {
        std::error_code ignored;
        fs::remove(temp, ignored);
        return Status::Fail(Error::Io, "short write");
    }

#ifdef _WIN32
    if (MoveFileExW(temp.c_str(), target.c_str(), MOVEFILE_REPLACE_EXISTING) == 0) {
        std::error_code ignored;
        fs::remove(temp, ignored);
        return Status::Fail(Error::Io, "cannot replace " + target.string());
    }
#else
    if (::rename(temp.c_str(), target.c_str()) != 0) {
        std::error_code ignored;
        fs::remove(temp, ignored);
        return Status::Fail(Error::Io, "cannot replace " + target.string());
    }
#endif
    return Status::Ok();
}

} // Anonymous namespace

LocalHost::LocalHost(fs::path root_) : root{std::move(root_)} {}

std::string LocalHost::Name() const {
    return "local";
}

fs::path LocalHost::Map(std::string_view path) const {
    return root / fs::path{std::string{path}};
}

Status LocalHost::Stat(std::string_view path, Entry& out) const {
    if (!IsValidPath(path)) {
        return Status::Fail(Error::Protocol, "invalid path");
    }

    const fs::path full = Map(path);
    std::error_code ec;
    const fs::file_status status = fs::status(full, ec);
    if (ec || !fs::exists(status)) {
        return Status::Fail(Error::NotFound, std::string{path});
    }

    out = {};
    out.path = std::string{path};
    out.is_dir = fs::is_directory(status);
    if (out.is_dir) {
        return Status::Ok();
    }
    if (!fs::is_regular_file(status)) {
        return Status::Fail(Error::Protocol, "not a regular file");
    }

    out.size = static_cast<u64>(fs::file_size(full, ec));
    if (ec) {
        return Status::Fail(Error::Io, ec.message());
    }
    const auto digest = HashFile(full);
    if (!digest) {
        return Status::Fail(Error::Io, "cannot read " + std::string{path});
    }
    out.revision = DigestToString(*digest);
    return Status::Ok();
}

Status LocalHost::List(std::string_view prefix, std::vector<Entry>& out) const {
    out.clear();
    if (!prefix.empty() && !IsValidPath(prefix)) {
        return Status::Fail(Error::Protocol, "invalid path");
    }

    const fs::path start = prefix.empty() ? root : Map(prefix);
    std::error_code ec;
    if (!fs::is_directory(start, ec)) {
        return Status::Fail(Error::NotFound, std::string{prefix});
    }

    for (fs::recursive_directory_iterator it{start, ec}, end; !ec && it != end; it.increment(ec)) {
        const fs::path relative = it->path().lexically_relative(root);
        if (relative.empty()) {
            continue;
        }

        Entry entry{};
        entry.path = relative.generic_string();
        if (IsTempName(relative.filename().string())) {
            continue;
        }

        const fs::file_status status = fs::symlink_status(it->path(), ec);
        if (ec) {
            break;
        }
        entry.is_dir = fs::is_directory(status);
        if (!entry.is_dir && fs::is_regular_file(status)) {
            entry.size = static_cast<u64>(fs::file_size(it->path(), ec));
            if (ec) {
                break;
            }
        }
        out.push_back(std::move(entry));
    }

    if (ec) {
        return Status::Fail(Error::Io, ec.message());
    }
    std::ranges::sort(out, {}, &Entry::path);
    return Status::Ok();
}

Status LocalHost::Download(std::string_view path, std::vector<u8>& out, Entry* meta) const {
    if (!IsValidPath(path)) {
        return Status::Fail(Error::Protocol, "invalid path");
    }

    Entry entry{};
    const Status stat = Stat(path, entry);
    if (!stat) {
        return stat;
    }
    if (entry.is_dir) {
        return Status::Fail(Error::Protocol, "is a directory");
    }
    if (entry.size > MaxReadSize) {
        return Status::Fail(Error::Io, "file too large");
    }

    FILE* file = OpenBinary(Map(path), "rb");
    if (file == nullptr) {
        return Status::Fail(Error::NotFound, std::string{path});
    }
    out.resize(static_cast<size_t>(entry.size));
    const size_t read = out.empty() ? 0 : std::fread(out.data(), 1, out.size(), file);
    std::fclose(file);
    if (read != out.size()) {
        out.clear();
        return Status::Fail(Error::Io, "short read");
    }

    if (meta != nullptr) {
        *meta = std::move(entry);
    }
    return Status::Ok();
}

Status LocalHost::Upload(std::string_view path, std::span<const u8> data,
                         const Precondition& precondition, Entry* out) {
    if (!IsValidPath(path)) {
        return Status::Fail(Error::Protocol, "invalid path");
    }

    const fs::path target = Map(path);
    if (precondition.kind == Precondition::Kind::Match) {
        Entry current{};
        const Status stat = Stat(path, current);
        if (!stat) {
            return stat.error == Error::NotFound
                       ? Status::Fail(Error::PreconditionFailed, "file is gone")
                       : stat;
        }
        if (!current.revision || *current.revision != precondition.revision) {
            return Status::Fail(Error::PreconditionFailed, "revision changed");
        }
    }

    std::error_code ec;
    fs::create_directories(target.parent_path(), ec);
    if (ec) {
        return Status::Fail(Error::Io, ec.message());
    }

    const Status written = precondition.kind == Precondition::Kind::Absent
                               ? WriteExclusive(target, data)
                               : WriteAtomic(target, data);
    if (!written) {
        return written;
    }

    if (out != nullptr) {
        out->path = std::string{path};
        out->is_dir = false;
        out->size = data.size();
        out->revision = DigestToString(HashBytes(data));
    }
    return Status::Ok();
}

Status LocalHost::Delete(std::string_view path) {
    if (!IsValidPath(path)) {
        return Status::Fail(Error::Protocol, "invalid path");
    }

    std::error_code ec;
    const bool removed = fs::remove(Map(path), ec);
    if (ec) {
        return Status::Fail(Error::Io, ec.message());
    }
    if (!removed) {
        return Status::Fail(Error::NotFound, std::string{path});
    }
    return Status::Ok();
}

} // namespace Core::Cloud
