// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QObject>

class GameLibraryUiTest : public QObject {
    Q_OBJECT

public:
    Q_INVOKABLE void requestAddDirectory();

private slots:
    void init();
    void treeRowsFollowExpansion();
    void treeRowsFilterAndCount();
    void flatRowsFilter();
    void publishSortedScanOnce();
    void placeholderLoadsAndRequestsDirectory();

private:
    int add_directory_requests = 0;
};
