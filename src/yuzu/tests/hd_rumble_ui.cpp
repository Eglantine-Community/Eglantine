// SPDX-FileCopyrightText: Copyright 2027 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <QCoreApplication>
#include <QDir>
#include <QQmlError>
#include <QQuickItem>
#include <QQuickWidget>
#include <QStringList>
#include <QTest>
#include <QUrl>

#include "hd_rumble_ui.h"
#include "yuzu/tests/find_item.h"
#include "yuzu/util/qml_dialog.h"

namespace {

QString EvidenceDir() {
    return qEnvironmentVariable("EGLANTINE_UI_EVIDENCE_DIR");
}

class HdRumbleTestDialog final : public QmlDialog {
public:
    explicit HdRumbleTestDialog(FakeHdRumble* fake, QWidget* parent = nullptr) : QmlDialog{parent} {
        setObjectName(QStringLiteral("ConfigureHdRumbleTestDialog"));
        setWindowTitle(QStringLiteral("HD Rumble (RenHDrum)"));
        Expose(QStringLiteral("hdRumble"), fake);
        LoadQml(QUrl{QStringLiteral("qrc:/qml/ConfigureHdRumble.qml")});
        resize(640, 640);
    }
};

void SaveDialogEvidence(QWidget* widget, const QString& file_name) {
    const QString directory = EvidenceDir();
    if (directory.isEmpty() || widget == nullptr) {
        return;
    }
    QDir{}.mkpath(directory);
    widget->grab().save(directory + QStringLiteral("/") + file_name);
}

QVariantMap MakeSampleRow(const QString& key, const QString& label, const QString& help, int kind,
                          int min_val, int max_val, int step, int value, bool enabled) {
    return {
        {QStringLiteral("key"), key},
        {QStringLiteral("label"), label},
        {QStringLiteral("help"), help},
        {QStringLiteral("choices"), QStringList{}},
        {QStringLiteral("kind"), kind},
        {QStringLiteral("min"), min_val},
        {QStringLiteral("max"), max_val},
        {QStringLiteral("step"), step},
        {QStringLiteral("value"), value},
        {QStringLiteral("enabled"), enabled},
    };
}

}

FakeHdRumble::FakeHdRumble(QObject* parent) : QObject{parent} {
    row_list.append(MakeSampleRow(
        QStringLiteral("xbox_enabled"), QStringLiteral("HD Rumble on Xbox"),
        QStringLiteral(
            "The game's HD Rumble translated for the Xbox motors. Off: the standard rumble."),
        0, 0, 1, 1, 1, true));
    row_list.append(MakeSampleRow(
        QStringLiteral("xbox_trigger_rumble"), QStringLiteral("Trigger rumble"),
        QStringLiteral("Plays the game's rumble on the LT/RT trigger motors too."), 0, 0, 1, 1, 0,
        true));
    row_list.append(MakeSampleRow(
        QStringLiteral("xbox_reactive_triggers"), QStringLiteral("Reactive triggers"),
        QStringLiteral("LT/RT triggers pulse in sync with game rumble while held."), 0, 0, 1, 1, 1,
        true));
    row_list.append(MakeSampleRow(
        QStringLiteral("trigger_strength"), QStringLiteral("Trigger strength"),
        QStringLiteral("How hard triggers push back while held. 0 turns it off."), 1, 0, 125, 25,
        100, true));

    card_list.append(QVariantMap{
        {QStringLiteral("device"), 4u},
        {QStringLiteral("title"), QStringLiteral("Xbox Controller (Xbox One or newer)")},
        {QStringLiteral("connected"), false},
        {QStringLiteral("status"), QString{}},
        {QStringLiteral("rows"), QVariantList{0, 1, 2, 3}},
        {QStringLiteral("advancedRows"), QVariantList{}},
    });
}

void HdRumbleUiTest::missingLibraryShowsMissingMessage() {
    FakeHdRumble fake;
    fake.library_loaded = false;
    fake.library_status = QStringLiteral("missing");
    fake.library_file_name = QStringLiteral("renhdrum.dll");
    fake.library_required_version = QStringLiteral("0.9.3");

    HdRumbleTestDialog dialog{&fake};
    QCOMPARE(dialog.View()->status(), QQuickWidget::Ready);
    QVERIFY2(dialog.View()->errors().isEmpty(),
             qPrintable(dialog.View()->errors().isEmpty()
                            ? QString{}
                            : dialog.View()->errors().first().toString()));
    dialog.show();
    (void)QTest::qWaitForWindowExposed(&dialog, 1000);
    QCoreApplication::processEvents();

    QQuickItem* const root = dialog.View()->rootObject();
    QVERIFY(root != nullptr);
    QQuickItem* const missing = FindItem(root, QStringLiteral("libraryMissingText"));
    QQuickItem* const incompatible = FindItem(root, QStringLiteral("libraryIncompatibleText"));
    QVERIFY(missing != nullptr);
    QVERIFY(incompatible != nullptr);
    QCOMPARE(missing->isVisible(), true);
    QCOMPARE(incompatible->isVisible(), false);

    const QString text = missing->property("text").toString();
    QVERIFY(text.contains(QStringLiteral("renhdrum.dll")));
    QVERIFY(text.contains(QStringLiteral("was not found next to the emulator")));

    SaveDialogEvidence(&dialog, QStringLiteral("hd-rumble-missing.png"));
}

void HdRumbleUiTest::incompatibleLibraryShowsVersionMismatchMessage() {
    FakeHdRumble fake;
    fake.library_loaded = false;
    fake.library_status = QStringLiteral("incompatible");
    fake.library_file_name = QStringLiteral("renhdrum.dll");
    fake.library_found_version = QStringLiteral("0.8.0");
    fake.library_required_version = QStringLiteral("0.9.3");

    HdRumbleTestDialog dialog{&fake};
    QCOMPARE(dialog.View()->status(), QQuickWidget::Ready);
    QVERIFY2(dialog.View()->errors().isEmpty(),
             qPrintable(dialog.View()->errors().isEmpty()
                            ? QString{}
                            : dialog.View()->errors().first().toString()));
    dialog.show();
    (void)QTest::qWaitForWindowExposed(&dialog, 1000);
    QCoreApplication::processEvents();

    QQuickItem* const root = dialog.View()->rootObject();
    QVERIFY(root != nullptr);
    QQuickItem* const missing = FindItem(root, QStringLiteral("libraryMissingText"));
    QQuickItem* const incompatible = FindItem(root, QStringLiteral("libraryIncompatibleText"));
    QVERIFY(missing != nullptr);
    QVERIFY(incompatible != nullptr);
    QCOMPARE(missing->isVisible(), false);
    QCOMPARE(incompatible->isVisible(), true);

    const QString text = incompatible->property("text").toString();
    QVERIFY(text.contains(QStringLiteral("renhdrum.dll")));
    QVERIFY(text.contains(QStringLiteral("0.8.0")));
    QVERIFY(text.contains(QStringLiteral("0.9.3")));
    QVERIFY(text.contains(QStringLiteral("incompatible")));

    SaveDialogEvidence(&dialog, QStringLiteral("hd-rumble-incompatible.png"));
}

void HdRumbleUiTest::loadedLibraryHidesStatusMessages() {
    FakeHdRumble fake;
    fake.library_loaded = true;
    fake.library_status = QStringLiteral("loaded");
    fake.library_file_name = QStringLiteral("renhdrum.dll");
    fake.library_found_version = QStringLiteral("0.9.3");
    fake.library_required_version = QStringLiteral("0.9.3");

    HdRumbleTestDialog dialog{&fake};
    QCOMPARE(dialog.View()->status(), QQuickWidget::Ready);
    QVERIFY2(dialog.View()->errors().isEmpty(),
             qPrintable(dialog.View()->errors().isEmpty()
                            ? QString{}
                            : dialog.View()->errors().first().toString()));
    dialog.show();
    (void)QTest::qWaitForWindowExposed(&dialog, 1000);
    QCoreApplication::processEvents();

    QQuickItem* const root = dialog.View()->rootObject();
    QVERIFY(root != nullptr);
    QQuickItem* const missing = FindItem(root, QStringLiteral("libraryMissingText"));
    QQuickItem* const incompatible = FindItem(root, QStringLiteral("libraryIncompatibleText"));
    QVERIFY(missing != nullptr);
    QVERIFY(incompatible != nullptr);
    QCOMPARE(missing->isVisible(), false);
    QCOMPARE(incompatible->isVisible(), false);

    SaveDialogEvidence(&dialog, QStringLiteral("hd-rumble-loaded.png"));
}
