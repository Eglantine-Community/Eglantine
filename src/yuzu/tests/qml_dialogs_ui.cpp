// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <filesystem>
#include <QApplication>
#include <QDir>
#include <QQuickItem>
#include <QQuickWidget>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

#include "common/fs/path_util.h"
#include "qml_dialogs_ui.h"
#include "yuzu/about_dialog.h"
#include "yuzu/set_play_time_dialog.h"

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

void RequireLoaded(QmlDialog& dialog) {
    QQuickWidget* view = dialog.View();
    QVERIFY(view != nullptr);
    QCOMPARE(view->status(), QQuickWidget::Ready);
    QVERIFY(view->errors().isEmpty());
    QVERIFY(view->rootObject() != nullptr);
}

}

void QmlDialogsUiTest::setPlayTimeLoadsAndSplitsTime() {
    SetPlayTimeDialog dialog{nullptr, 3ULL * 3600 + 25 * 60 + 7};
    dialog.show();
    QVERIFY(QTest::qWaitForWindowExposed(&dialog, 1000));
    RequireLoaded(dialog);
    QCOMPARE(dialog.objectName(), QStringLiteral("setPlayTimeDialog"));
    QCOMPARE(dialog.windowTitle(), QStringLiteral("Set Play Time Data"));
    QCOMPARE(dialog.hours(), 3);
    QCOMPARE(dialog.minutes(), 25);
    QCOMPARE(dialog.seconds(), 7);
    QVERIFY(dialog.error().isEmpty());
    QVERIFY(dialog.View()->rootObject()->findChild<QQuickItem*>(QStringLiteral("hoursSpinBox")));
    SaveScreenshot(&dialog, QStringLiteral("set-play-time.png"));

    dialog.setHours(12);
    dialog.setMinutes(0);
    dialog.setSeconds(30);
    QCOMPARE(dialog.GetTotalSeconds(), 12ULL * 3600 + 30);
    QMetaObject::invokeMethod(&dialog, "accept");
    QCOMPARE(dialog.result(), static_cast<int>(QDialog::Accepted));
}

void QmlDialogsUiTest::setPlayTimeClampsAndReportsMaximum() {
    SetPlayTimeDialog dialog{nullptr, 0};
    QSignalSpy spy{&dialog, &SetPlayTimeDialog::timeChanged};
    dialog.setMinutes(75);
    QCOMPARE(dialog.minutes(), 59);
    dialog.setSeconds(-4);
    QCOMPARE(dialog.seconds(), 0);
    dialog.setHours(SetPlayTimeDialog::MaxHours);
    QVERIFY(dialog.error().isEmpty());
    dialog.setMinutes(1);
    QVERIFY(dialog.error().contains(QStringLiteral("maximum")));
    QVERIFY(spy.count() >= 3);
}

void QmlDialogsUiTest::setPlayTimeEscapeRejects() {
    SetPlayTimeDialog dialog{nullptr, 60};
    dialog.show();
    QVERIFY(QTest::qWaitForWindowExposed(&dialog, 1000));
    QTest::keyClick(&dialog, Qt::Key_Escape);
    QCOMPARE(dialog.result(), static_cast<int>(QDialog::Rejected));
}

void QmlDialogsUiTest::aboutShowsBuildAndAccepts() {
    AboutDialog dialog{nullptr};
    dialog.show();
    QVERIFY(QTest::qWaitForWindowExposed(&dialog, 1000));
    RequireLoaded(dialog);
    QCOMPARE(dialog.windowTitle(), QStringLiteral("About Eglantine"));
    QVERIFY(!dialog.buildName().isEmpty());
    QVERIFY(dialog.buildDetails().contains(QStringLiteral(" | ")));
    QVERIFY(dialog.View()->rootObject()->findChild<QQuickItem*>(QStringLiteral("aboutLinks")));
    SaveScreenshot(&dialog, QStringLiteral("about.png"));
    QMetaObject::invokeMethod(&dialog, "accept");
    QCOMPARE(dialog.result(), static_cast<int>(QDialog::Accepted));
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
    QmlDialogsUiTest test;
    return QTest::qExec(&test, argc, argv);
}
