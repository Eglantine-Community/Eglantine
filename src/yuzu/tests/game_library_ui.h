// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QObject>
#include <QVariantList>

class GameRowsModel;

class LibraryTestModel : public QObject {
    Q_OBJECT
    Q_PROPERTY(QObject* flatRows READ flatRows CONSTANT)
    Q_PROPERTY(QObject* treeRows READ treeRows CONSTANT)
    Q_PROPERTY(int iconPercent READ iconPercent CONSTANT)
    Q_PROPERTY(int appearance READ appearance CONSTANT)
    Q_PROPERTY(bool showNames READ showNames CONSTANT)
    Q_PROPERTY(bool showPath READ showPath CONSTANT)
    Q_PROPERTY(bool borders READ borders CONSTANT)
    Q_PROPERTY(bool cartridge READ cartridge CONSTANT)
    Q_PROPERTY(bool populating READ populating CONSTANT)
    Q_PROPERTY(QVariantList columns READ columns CONSTANT)

public:
    LibraryTestModel(GameRowsModel* flat, GameRowsModel* tree);
    QObject* flatRows() const;
    QObject* treeRows() const;
    int iconPercent() const { return 16; }
    Q_INVOKABLE qreal opacityAt(int) const { return 1.0; }
    int appearance() const { return 0; }
    bool showNames() const { return true; }
    bool showPath() const { return true; }
    bool borders() const { return false; }
    bool cartridge() const { return false; }
    bool populating() const { return false; }
    QVariantList columns() const { return {}; }
    Q_INVOKABLE void setCurrentRow(int row) { current = row; }
    Q_INVOKABLE bool handleKey(int key, int row);
    Q_INVOKABLE void activate(int row) { activated = row; }
    Q_INVOKABLE void clicked(int, qreal, qreal) {}
    Q_INVOKABLE void pressedEmpty() {}
    Q_INVOKABLE void contextMenu(int, qreal, qreal) {}
    Q_INVOKABLE void closeDetails() {}
    Q_INVOKABLE void revealInFileManager(const QString&) {}
    int current{-1};
    int activated{-1};

private:
    GameRowsModel* flat_;
    GameRowsModel* tree_;
};

class GameLibraryUiTest : public QObject {
    Q_OBJECT

public:
    Q_INVOKABLE void requestAddDirectory();

private slots:
    void init();
    void librarySettingsIgnoreUnrelatedChanges();
    void treeRowsFollowExpansion();
    void treeRowsFilterAndCount();
    void flatRowsFilter();
    void publishSortedScanOnce();
    void placeholderLoadsAndRequestsDirectory();
    void renderedLibraryViews_data();
    void renderedLibraryViews();

private:
    int add_directory_requests = 0;
};
