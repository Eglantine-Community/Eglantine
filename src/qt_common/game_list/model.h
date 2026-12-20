// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <memory>
#include <QFileSystemWatcher>
#include <QStandardItemModel>
#include <QStringList>
#include <QVector>

#include "common/common_types.h"
#include "frontend_common/play_time_manager.h"
#include "qt_common/config/uisettings.h"
#include "qt_common/game_list/scan_gate.h"

namespace Core {
class System;
}

class GameListDir;
class GameListWorker;
class QStandardItem;

namespace FileSys {
class ManualContentProvider;
class VfsFilesystem;
}

class GameListModel : public QStandardItemModel {
    Q_OBJECT

public:
    enum Column {
        COLUMN_NAME,
        COLUMN_FILE_TYPE,
        COLUMN_SIZE,
        COLUMN_PLAY_TIME,
        COLUMN_ADD_ONS,
        COLUMN_PATH,
        COLUMN_COUNT,
    };

    explicit GameListModel(std::shared_ptr<FileSys::VfsFilesystem> vfs_,
                           FileSys::ManualContentProvider* provider_,
                           const PlayTime::PlayTimeManager& play_time_manager_,
                           Core::System& system_, QObject* parent = nullptr);
    ~GameListModel() override;

    void AddDirEntry(GameListDir* entry_items);
    void AddEntry(const QList<QStandardItem*>& entry_items, GameListDir* parent);
    void ShowCachedScan(const QStringList& watch_list);
    void ResetForVerifiedScan();
    void DonePopulating(const QStringList& watch_list);

    bool IsVerifying() const {
        return gate.Verifying();
    }
    bool IsShowingSnapshot() const {
        return gate.ShowingSnapshot();
    }
    bool IsContentReady() const {
        return gate.ContentReady();
    }
    bool DeferLaunch() const {
        return gate.DeferLaunch();
    }

    void PopulateAsync(QVector<UISettings::GameDir>& game_dirs);
    void WorkerEvent();
    void SetScanEnabled(bool enabled);

    bool IsEmpty() const;

    void ToggleFavorite(u64 program_id);

    void RefreshContent(bool reload_keys = false);
    void InvalidateCache();
    void QueuePathChange(const QString& path);
    void UpdatePlayTime(u64 program_id);

    void RetranslateUI();

    void SetFlat(bool flat);

signals:
    void ShowList(bool show);
    void RowsReady();
    void PopulatingCompleted();
    void PopulatingStarted();
    void SaveConfig();

private:
    friend class GameListWorker;

    void AddFavorite(u64 program_id);
    void RemoveFavorite(u64 program_id);
    void StartScan(QVector<UISettings::GameDir>& game_dirs, const QStringList& changed_paths);
    void FinishRows();
    void SetWatchedPaths(const QStringList& paths);
    void ScheduleDirectoryChanges();
    void ResetExternalWatcher();
    void StopWorker();

    bool scan_enabled = true;
    GameListScanGate::Gate gate;
    bool scan_queued = false;
    bool content_changed = false;
    bool keys_changed = false;
    QStringList changed_paths;

    std::shared_ptr<FileSys::VfsFilesystem> vfs;
    FileSys::ManualContentProvider* provider;
    const PlayTime::PlayTimeManager& play_time_manager;
    Core::System& system;

    std::unique_ptr<GameListWorker> current_worker;
    QFileSystemWatcher* watcher = nullptr;
    QFileSystemWatcher* external_watcher = nullptr;
};
