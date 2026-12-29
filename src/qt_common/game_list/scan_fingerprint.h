// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-FileCopyrightText: Copyright 2026 Lichii Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <filesystem>
#include <functional>
#include <optional>

#include <QCryptographicHash>
#include <QDataStream>
#include <QFileInfo>
#include <QList>
#include <QMap>
#include <QPair>
#include <QStringList>

#include "common/common_types.h"
#include "core/loader/loose_metadata.h"
#include "qt_common/game_list/discovery.h"
#include "qt_common/game_list/scan_cache.h"

namespace GameListScanVerify {

struct ContextInputs {
    u32 language{};
    u32 region{};
    std::string locale;
    bool use_dev_keys{};
    bool external_content_from_folders{};
    QString nand_dir;
    QString sdmc_dir;
    QString load_dir;
    QStringList external_content_dirs;
    QList<QPair<QString, std::optional<GameListScanCache::Stamp>>> keys;
};

inline QByteArray FingerprintContext(const ContextInputs& inputs) {
    QByteArray data;
    QDataStream out{&data, QIODevice::WriteOnly};
    out << quint32(inputs.language) << quint32(inputs.region)
        << QString::fromStdString(inputs.locale) << inputs.use_dev_keys
        << inputs.external_content_from_folders << inputs.nand_dir << inputs.sdmc_dir
        << inputs.load_dir << inputs.external_content_dirs;
    for (const auto& [path, stamp] : inputs.keys) {
        out << path << stamp.has_value();
        if (stamp) {
            out << *stamp;
        }
    }
    return QCryptographicHash::hash(data, QCryptographicHash::Sha256);
}

inline void AppendTreeStamps(QDataStream& out, const std::filesystem::path& path, unsigned depth,
                             const std::function<bool()>& stopped) {
    const auto key = GameListScanCache::ToString(path);
    const auto stamp = GameListScanCache::ReadStamp(key);
    out << key << stamp.has_value();
    if (stamp) {
        out << *stamp;
    }
    if (!depth || (stopped && stopped())) {
        return;
    }
    const auto entries = GameListDiscovery::ReadDirectory(path, [&] {
        return stopped && stopped();
    });
    out << entries.error;
    for (const auto& file : entries.files) {
        const auto file_key = GameListScanCache::ToString(file);
        const auto file_stamp = GameListScanCache::ReadStamp(file_key);
        out << file_key << file_stamp.has_value();
        if (file_stamp) {
            out << *file_stamp;
        }
    }
    for (const auto& directory : entries.directories) {
        if (stopped && stopped()) {
            break;
        }
        AppendTreeStamps(out, directory, depth - 1, stopped);
    }
}

inline QByteArray FingerprintTree(const QString& path, unsigned depth,
                                  const std::function<bool()>& stopped = {}) {
    QByteArray data;
    QDataStream out{&data, QIODevice::WriteOnly};
    AppendTreeStamps(out, std::filesystem::path{path.toStdU16String()}, depth, stopped);
    return QCryptographicHash::hash(data, QCryptographicHash::Sha256);
}

inline bool SnapshotReplayable(const GameListScanCache::Cache& previous, const QByteArray& context,
                               const QList<GameListScanCache::Source>& sources) {
    if (previous.context != context || sources.isEmpty() ||
        sources.size() != previous.sources.size()) {
        return false;
    }
    for (qsizetype i = 0; i < sources.size(); ++i) {
        const auto& current = sources.at(i);
        const auto& cached = previous.sources.at(i);
        if (current.path != cached.path || current.deep_scan != cached.deep_scan) {
            return false;
        }
    }
    return true;
}

inline bool DirectoryStampMatches(const GameListScanCache::Directory& cached,
                                  const std::optional<GameListScanCache::Stamp>& stamp) {
    if (stamp) {
        return cached.present && cached.stamp == *stamp;
    }
    return !cached.present;
}

inline bool FileUnchanged(const GameListScanCache::File& cached,
                          const GameListScanCache::Stamp& stamp,
                          const QMap<QString, GameListScanCache::Stamp>& sidecars,
                          bool compatible) {
    return compatible && cached.stamp == stamp && cached.sidecars == sidecars;
}

inline bool FileAffected(const QStringList& paths, const QString& path) {
    return paths.isEmpty() || std::ranges::any_of(paths, [&](const QString& changed) {
               return path == changed || QFileInfo{path}.path() == changed ||
                      GameListScanCache::InDirectory(path, changed);
           });
}

inline bool VerifyStorageChanged(const QStringList& changed_paths, const QStringList& roots) {
    if (changed_paths.isEmpty()) {
        return true;
    }
    return std::ranges::any_of(changed_paths, [&](const auto& path) {
        return std::ranges::any_of(roots, [&](const auto& root) {
            return GameListScanCache::InDirectory(path, root) ||
                   GameListScanCache::InDirectory(root, path);
        });
    });
}

inline bool SameVisibleRows(const GameListScanCache::Cache& a, const GameListScanCache::Cache& b) {
    if (a.sources.size() != b.sources.size()) {
        return false;
    }
    for (qsizetype i = 0; i < a.sources.size(); ++i) {
        const auto& left = a.sources.at(i);
        const auto& right = b.sources.at(i);
        if (left.path != right.path || left.installed_rows != right.installed_rows) {
            return false;
        }
        if (left.directories.value(left.path).present !=
            right.directories.value(right.path).present) {
            return false;
        }
        const auto visible = [](const GameListScanCache::Source& source) {
            QList<GameListScanCache::Row> rows;
            for (const auto& file : source.files) {
                rows.append(file.rows);
            }
            return rows;
        };
        if (visible(left) != visible(right)) {
            return false;
        }
    }
    return true;
}

struct LooseSidecarScan {
    QMap<QString, GameListScanCache::Stamp> stamps;
    QStringList directories;
    QStringList files;
};

template <typename Read>
LooseSidecarScan ReadLooseSidecars(const QString& path, Read&& read,
                                   const QMap<QString, GameListScanCache::Stamp>* cached = nullptr,
                                   const QStringList& changed_paths = {}) {
    namespace fs = std::filesystem;
    LooseSidecarScan result;
    const auto collect = [&](const GameListDiscovery::DirectoryEntries& entries) {
        for (const auto& entry : entries.files) {
            const auto name = GameListScanCache::ToString(entry.filename());
            if (!Loader::LooseMetadata::IsSidecar(name.toStdString())) {
                continue;
            }
            const auto sidecar = GameListScanCache::ToString(entry);
            auto stamp = std::optional<GameListScanCache::Stamp>{};
            if (cached && !FileAffected(changed_paths, sidecar)) {
                if (const auto it = cached->constFind(sidecar); it != cached->cend()) {
                    stamp = it.value();
                }
            }
            if (!stamp) {
                stamp = GameListScanCache::ReadStamp(sidecar);
            }
            if (stamp) {
                result.stamps.insert(sidecar, *stamp);
                if (!result.files.contains(sidecar)) {
                    result.files.append(sidecar);
                }
            }
        }
    };
    for (const auto& directory : GameListScanCache::LooseMetadataDirectories(path)) {
        const fs::path native{directory.toStdU16String()};
        const auto entries = read(native);
        if (entries.present) {
            result.directories.append(directory);
        }
        collect(entries);
        const auto control = native / "control";
        const auto control_entries = read(control);
        if (control_entries.present) {
            result.directories.append(GameListScanCache::ToString(control));
        }
        collect(control_entries);
    }
    result.directories.removeDuplicates();
    return result;
}

}
