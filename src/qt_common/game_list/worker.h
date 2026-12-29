// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <atomic>
#include <condition_variable>
#include <deque>
#include <filesystem>
#include <functional>
#include <memory>
#include <mutex>
#include <optional>
#include <string>
#include <vector>

#include <QByteArray>
#include <QList>
#include <QMap>
#include <QObject>
#include <QRunnable>
#include <QString>
#include <QStringList>

#include "common/thread.h"
#include "core/file_sys/registered_cache.h"
#include "frontend_common/play_time_manager.h"
#include "qt_common/config/uisettings.h"
#include "qt_common/game_list/scan_cache.h"

namespace Core {
class System;
}

class GameListDir;
class GameListModel;
class QStandardItem;
enum class GameListItemType;

namespace FileSys {
class NCA;
class PatchManager;
class VfsFilesystem;
}

namespace Loader {
class AppLoader;
}

struct GameListPatchInfo {
    QString add_ons;
    QString version;
};

GameListPatchInfo ReadGameListPatchInfo(Loader::AppLoader& loader,
                                        const FileSys::PatchManager& patch);

class GameListWorker : public QObject, public QRunnable {
    Q_OBJECT

public:
    explicit GameListWorker(std::shared_ptr<FileSys::VfsFilesystem> vfs_,
                            FileSys::ManualContentProvider* provider_,
                            QVector<UISettings::GameDir>& game_dirs_,
                            const PlayTime::PlayTimeManager& play_time_manager_,
                            Core::System& system_, QStringList changed_paths = {},
                            bool publish_snapshot = true);
    ~GameListWorker() override;

    void run() override;

    void Stop();

public:
    void ProcessEvents(GameListModel* model);

signals:
    void DataAvailable();

private:
    template <typename F>
    void RecordEvent(F&& func);

private:
    QList<GameListScanCache::Row> ScanInstalledTitles(GameListItemType type);
    std::optional<QList<GameListScanCache::Row>> ScanFile(const QString& path);
    void ScanManualContent(const QString& path, GameListScanCache::File& cached);
    bool RestoreManualContent(const QString& path, const GameListScanCache::File& cached);
    void PublishRows(const GameListScanCache::Cache& cache, bool reset);
    const QByteArray& TitleConfiguration(u64 program_id);

    std::shared_ptr<FileSys::VfsFilesystem> vfs;
    FileSys::ManualContentProvider* provider;
    QVector<UISettings::GameDir> game_dirs;
    const PlayTime::PlayTimeManager& play_time_manager;
    QStringList changed_paths;
    bool publish_snapshot;

    QMap<quint64, QByteArray> title_configurations;

    std::mutex lock;
    std::condition_variable cv;
    std::deque<std::function<void(GameListModel*)>> queued_events;
    std::atomic_bool stop_requested = false;
    Common::Event processing_completed;

    Core::System& system;
};
