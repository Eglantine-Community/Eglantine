// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <filesystem>
#include <vector>
#include <QApplication>
#include <QDir>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWidget>
#include <QSignalSpy>
#include <QStandardItemModel>
#include <QTemporaryDir>
#include <QTest>

#include "common/fs/path_util.h"
#include "game_library_ui.h"
#include "qt_common/config/uisettings.h"
#include "qt_common/game_list/game_list_p.h"
#include "yuzu/configuration/settings_theme.h"
#include "yuzu/game/game_rows_model.h"
#include "yuzu/util/theme_icon_provider.h"

namespace {

void SaveScreenshot(QWidget* widget, const QString& name) {
    const QString directory = qEnvironmentVariable("EGLANTINE_UI_EVIDENCE_DIR");
    if (directory.isEmpty()) {
        return;
    }
    QCoreApplication::processEvents();
    QDir{}.mkpath(directory);
    widget->grab().save(directory + QStringLiteral("/") + name);
}

QStandardItem* MakeGame(const QString& path, const QString& title, u64 program_id) {
    return new GameListItemPath(path, std::vector<u8>{}, title, QStringLiteral("NSP"), program_id,
                                0, QString{});
}

void FillTree(QStandardItemModel& model) {
    UISettings::values.game_dirs.clear();
    UISettings::values.game_dirs.append(UISettings::GameDir{"/games/a", false, true});
    UISettings::values.game_dirs.append(UISettings::GameDir{"/games/b", false, false});
    UISettings::values.favorited_ids.clear();

    auto* first = new GameListDir(UISettings::values.game_dirs[0]);
    first->appendRow(MakeGame(QStringLiteral("/games/a/zelda.nsp"), QStringLiteral("Zelda"),
                              0x0100000000010000ULL));
    first->appendRow(MakeGame(QStringLiteral("/games/a/mario.nsp"), QStringLiteral("Mario Kart"),
                              0x0100000000020000ULL));
    auto* second = new GameListDir(UISettings::values.game_dirs[1]);
    second->appendRow(MakeGame(QStringLiteral("/games/b/metroid.nsp"), QStringLiteral("Metroid"),
                               0x0100000000030000ULL));
    model.appendRow(new GameListFavorites());
    model.appendRow(first);
    model.appendRow(second);
    model.appendRow(new GameListAddDir());
}

QStringList Titles(const GameRowsModel& rows) {
    QStringList titles;
    for (int row = 0; row < rows.count(); ++row) {
        const QModelIndex index = rows.index(row);
        if (rows.data(index, GameRowsModel::KindRole).toInt() == GameRowsModel::Game) {
            titles << rows.data(index, GameRowsModel::TitleRole).toString();
        } else {
            titles << QStringLiteral("[%1]").arg(
                rows.data(index, GameRowsModel::KindRole).toInt());
        }
    }
    return titles;
}

}

void GameLibraryUiTest::requestAddDirectory() {
    ++add_directory_requests;
}

void GameLibraryUiTest::init() {
    UISettings::values.row_1_text_id.SetValue(3);
    UISettings::values.row_2_text_id.SetValue(4);
    UISettings::values.favorites_expanded.SetValue(true);
}

void GameLibraryUiTest::treeRowsFollowExpansion() {
    QStandardItemModel model;
    FillTree(model);
    GameRowsModel rows{&model, true};
    rows.Rebuild();

    QCOMPARE(rows.count(), 5);
    QCOMPARE(rows.Total(), 3);
    QCOMPARE(rows.Visible(), 3);
    QCOMPARE(rows.data(rows.index(0), GameRowsModel::KindRole).toInt(),
             static_cast<int>(GameRowsModel::Section));
    QVERIFY(rows.data(rows.index(0), GameRowsModel::ExpandedRole).toBool());
    QCOMPARE(rows.data(rows.index(0), GameRowsModel::ChildCountRole).toInt(), 2);
    QVERIFY(rows.isGame(1));
    QVERIFY(rows.isGame(2));
    QVERIFY(!rows.data(rows.index(3), GameRowsModel::ExpandedRole).toBool());
    QCOMPARE(rows.data(rows.index(4), GameRowsModel::KindRole).toInt(),
             static_cast<int>(GameRowsModel::AddDirectory));

    rows.toggleExpanded(3);
    QCoreApplication::processEvents();
    QVERIFY(UISettings::values.game_dirs[1].expanded);
    QCOMPARE(rows.count(), 6);
    QCOMPARE(rows.data(rows.index(4), GameRowsModel::TitleRole).toString(),
             QStringLiteral("Metroid"));
    QCOMPARE(rows.SourceIndex(4).data(GameListItemPath::FullPathRole).toString(),
             QStringLiteral("/games/b/metroid.nsp"));
    QCOMPARE(rows.RowOf(rows.SourceIndex(4)), 4);

    rows.toggleExpanded(0);
    QCoreApplication::processEvents();
    QVERIFY(!UISettings::values.game_dirs[0].expanded);
    QCOMPARE(rows.count(), 4);
}

void GameLibraryUiTest::treeRowsFilterAndCount() {
    QStandardItemModel model;
    FillTree(model);
    GameRowsModel rows{&model, true};
    rows.Rebuild();

    rows.SetFilter(QStringLiteral("kart"));
    QCoreApplication::processEvents();
    QCOMPARE(rows.Visible(), 1);
    QCOMPARE(rows.Total(), 3);
    QCOMPARE(Titles(rows), (QStringList{QStringLiteral("[1]"), QStringLiteral("Mario Kart"),
                                        QStringLiteral("[2]")}));

    rows.SetFilter(QStringLiteral("zelda"));
    QCOMPARE(rows.Visible(), 1);
    QCOMPARE(rows.count(), 3);

    rows.SetFilter({});
    QCoreApplication::processEvents();
    QCOMPARE(rows.Visible(), 3);
    QCOMPARE(rows.count(), 5);
}

void GameLibraryUiTest::flatRowsFilter() {
    UISettings::values.favorited_ids.clear();
    QStandardItemModel model;
    model.appendRow(MakeGame(QStringLiteral("/g/zelda.nsp"), QStringLiteral("Zelda"),
                             0x0100000000010000ULL));
    model.appendRow(MakeGame(QStringLiteral("/g/metroid.nsp"), QStringLiteral("Metroid"),
                             0x0100000000030000ULL));
    GameRowsModel rows{&model, false};
    rows.Rebuild();
    QCOMPARE(rows.count(), 2);
    QCOMPARE(rows.Total(), 2);

    rows.SetFilter(QStringLiteral("metr"));
    QCoreApplication::processEvents();
    QCOMPARE(rows.count(), 1);
    QCOMPARE(rows.Visible(), 1);
    QCOMPARE(rows.data(rows.index(0), GameRowsModel::TitleRole).toString(),
             QStringLiteral("Metroid"));

    model.removeRow(1);
    QCOMPARE(rows.count(), 0);
}

void GameLibraryUiTest::publishSortedScanOnce() {
    QStandardItemModel model;
    GameRowsModel rows{&model, false};
    QSignalSpy inserts{&rows, &QAbstractItemModel::rowsInserted};
    rows.SetPopulating(true);
    model.appendRow(MakeGame(QStringLiteral("/g/zelda.nsp"), QStringLiteral("Zelda"), 1));
    QCoreApplication::processEvents();
    QCOMPARE(rows.count(), 0);
    model.appendRow(MakeGame(QStringLiteral("/g/metroid.nsp"), QStringLiteral("Metroid"), 2));
    rows.SetFilter(QStringLiteral("e"));
    model.sort(0);
    QCoreApplication::processEvents();
    QCOMPARE(rows.count(), 0);
    rows.SetPopulating(false);
    QCOMPARE(inserts.count(), 1);
    QCOMPARE(Titles(rows), QStringList({QStringLiteral("Metroid"), QStringLiteral("Zelda")}));
    rows.SetFilter(QStringLiteral("metr"));
    QCOMPARE(rows.count(), 1);
}

void GameLibraryUiTest::placeholderLoadsAndRequestsDirectory() {
    SettingsTheme theme;
    QQuickWidget view;
    theme.Update(view.palette());
    view.setResizeMode(QQuickWidget::SizeRootObjectToView);
    view.engine()->addImageProvider(QStringLiteral("themeicon"), new ThemeIconProvider{&view});
    view.rootContext()->setContextProperty(QStringLiteral("theme"), &theme);
    view.rootContext()->setContextProperty(QStringLiteral("placeholder"), this);
    view.setSource(QUrl{QStringLiteral("qrc:/qml/GameListPlaceholder.qml")});
    view.resize(640, 480);
    view.show();
    QVERIFY(QTest::qWaitForWindowExposed(&view, 1000));
    QCOMPARE(view.status(), QQuickWidget::Ready);
    QVERIFY(view.errors().isEmpty());
    QQuickItem* root = view.rootObject();
    QVERIFY(root != nullptr);
    auto* text = root->findChild<QQuickItem*>(QStringLiteral("gameListPlaceholderText"));
    QVERIFY(text != nullptr);
    QCOMPARE(text->property("text").toString(),
             QStringLiteral("Double-click to add a new folder to the game list"));
    SaveScreenshot(&view, QStringLiteral("game-list-placeholder.png"));

    add_directory_requests = 0;
    QTest::mouseDClick(&view, Qt::LeftButton, Qt::NoModifier, QPoint{320, 240});
    QTRY_COMPARE(add_directory_requests, 1);
}

int main(int argc, char** argv) {
    QTemporaryDir scratch;
    if (!scratch.isValid()) {
        return 1;
    }
    qputenv("XDG_CONFIG_HOME", (scratch.path() + QStringLiteral("/config")).toUtf8());
    qputenv("XDG_DATA_HOME", (scratch.path() + QStringLiteral("/data")).toUtf8());
    qputenv("XDG_CACHE_HOME", (scratch.path() + QStringLiteral("/cache")).toUtf8());
    qputenv("HOME", scratch.path().toUtf8());
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) {
        qputenv("QT_QPA_PLATFORM", "offscreen");
    }
    if (qEnvironmentVariableIsEmpty("QT_QUICK_BACKEND")) {
        qputenv("QT_QUICK_BACKEND", "software");
    }
    std::error_code error;
    std::filesystem::current_path(scratch.path().toStdString(), error);
    Common::FS::CreateEdenPaths();

    QApplication app{argc, argv};
    GameLibraryUiTest test;
    return QTest::qExec(&test, argc, argv);
}
