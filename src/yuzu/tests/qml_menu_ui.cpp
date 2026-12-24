// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <QAction>
#include <QActionGroup>
#include <QApplication>
#include <QColor>
#include <QDialog>
#include <QMainWindow>
#include <QMenu>
#include <QSignalSpy>
#include <QTest>
#include <QTimer>
#include <QVariantMap>

#include "qml_menu_ui.h"
#include "yuzu/configuration/settings_frame.h"
#include "yuzu/util/qml_menu.h"
#include "yuzu/util/qml_status_bar.h"

namespace {

QStringList* captured_warnings = nullptr;

void CaptureWarnings(QtMsgType type, const QMessageLogContext&, const QString& message) {
    if (captured_warnings != nullptr && type != QtDebugMsg) {
        captured_warnings->append(message);
    }
}

QmlMenuPopup* ActivePopup() {
    return qobject_cast<QmlMenuPopup*>(QApplication::activePopupWidget());
}

}

void QmlMenuUiTest::displayTextStripsMnemonics() {
    QCOMPARE(QmlMenu::DisplayText(QStringLiteral("&File")), QStringLiteral("File"));
    QCOMPARE(QmlMenu::DisplayText(QStringLiteral("Save && &Quit")), QStringLiteral("Save & Quit"));
    QCOMPARE(QmlMenu::Mnemonic(QStringLiteral("Save && &Quit")), QLatin1Char('q'));
    QCOMPARE(QmlMenu::Mnemonic(QStringLiteral("Plain")), QChar{});
}

void QmlMenuUiTest::entriesDescribeActions() {
    QMenu menu;
    QAction* open = menu.addAction(QStringLiteral("&Open"));
    open->setShortcut(QKeySequence{QStringLiteral("Ctrl+O")});
    menu.addSeparator();
    QActionGroup group{&menu};
    QAction* first = menu.addAction(QStringLiteral("&Tree View"));
    first->setCheckable(true);
    first->setChecked(true);
    group.addAction(first);
    QAction* hidden = menu.addAction(QStringLiteral("Hidden"));
    hidden->setVisible(false);
    QAction* disabled = menu.addAction(QStringLiteral("Disabled"));
    disabled->setEnabled(false);
    QMenu* sub = menu.addMenu(QStringLiteral("&More"));
    sub->addAction(QStringLiteral("Leaf"));

    const QVariantList entries = QmlMenu::Entries(menu.actions());
    QCOMPARE(entries.size(), 5);
    const QVariantMap open_entry = entries[0].toMap();
    QCOMPARE(open_entry.value(QStringLiteral("text")).toString(), QStringLiteral("Open"));
    QCOMPARE(open_entry.value(QStringLiteral("mnemonic")).toString(), QStringLiteral("o"));
    QCOMPARE(open_entry.value(QStringLiteral("shortcut")).toString(),
             QKeySequence{QStringLiteral("Ctrl+O")}.toString(QKeySequence::NativeText));
    QVERIFY(entries[1].toMap().value(QStringLiteral("separator")).toBool());
    const QVariantMap radio = entries[2].toMap();
    QVERIFY(radio.value(QStringLiteral("checkable")).toBool());
    QVERIFY(radio.value(QStringLiteral("checked")).toBool());
    QVERIFY(radio.value(QStringLiteral("radio")).toBool());
    QVERIFY(!entries[3].toMap().value(QStringLiteral("enabled")).toBool());
    QVERIFY(entries[4].toMap().value(QStringLiteral("hasSubmenu")).toBool());
}

void QmlMenuUiTest::menuBarListsMenusAndExposesShortcuts() {
    QMainWindow window;
    auto* bar = new QmlMenuBar{&window};
    bar->setNativeMenuBar(false);
    window.setMenuWidget(bar);
    auto* file = new QMenu{&window};
    file->setTitle(QStringLiteral("&File"));
    QAction* quit = file->addAction(QStringLiteral("E&xit"));
    quit->setShortcut(QKeySequence{QStringLiteral("Ctrl+Q")});
    auto* help = new QMenu{&window};
    help->setTitle(QStringLiteral("&Help"));
    bar->addMenu(file);
    bar->addMenu(help);
    window.show();
    QVERIFY(QTest::qWaitForWindowExposed(&window, 1000));

    QCOMPARE(bar->status(), QQuickWidget::Ready);
    const QVariantList menus = bar->menus();
    QCOMPARE(menus.size(), 2);
    QCOMPARE(menus[0].toMap().value(QStringLiteral("text")).toString(), QStringLiteral("File"));
    QVERIFY(window.actions().contains(quit));

    QAction* late = file->addAction(QStringLiteral("Late"));
    QVERIFY(window.actions().contains(late));

    help->menuAction()->setVisible(false);
    QVERIFY(!bar->menus()[1].toMap().value(QStringLiteral("visible")).toBool());
}

void QmlMenuUiTest::menuPopupSizesToContent() {
    QMainWindow window;
    auto* bar = new QmlMenuBar{&window};
    bar->setNativeMenuBar(false);
    window.setMenuWidget(bar);
    auto* file = new QMenu{&window};
    file->setTitle(QStringLiteral("&File"));
    for (int i = 0; i < 8; ++i) {
        file->addAction(QStringLiteral("Entry %1").arg(i));
    }
    bar->addMenu(file);
    window.resize(400, 300);
    window.show();
    QVERIFY(QTest::qWaitForWindowExposed(&window, 1000));

    bar->openMenu(0);
    QTRY_VERIFY_WITH_TIMEOUT(ActivePopup() != nullptr, 1000);
    QmlMenuPopup* popup = ActivePopup();
    QVERIFY(popup->isVisible());
    QCOMPARE(popup->entries().size(), 8);
    QVERIFY2(popup->height() > 150, qPrintable(QString::number(popup->height())));
    QVERIFY(popup->width() >= 180);
    popup->closeAll();
}

void QmlMenuUiTest::execTriggersChosenAction() {
    QWidget host;
    host.show();
    QVERIFY(QTest::qWaitForWindowExposed(&host, 1000));
    QMenu menu;
    menu.addAction(QStringLiteral("First"));
    menu.addSeparator();
    QAction* second = menu.addAction(QStringLiteral("Second"));
    QSignalSpy triggered{second, &QAction::triggered};
    QSignalSpy menu_triggered{&menu, &QMenu::triggered};
    QSignalSpy shown{&menu, &QMenu::aboutToShow};

    QTimer::singleShot(50, [] {
        QmlMenuPopup* popup = ActivePopup();
        QVERIFY(popup != nullptr);
        QCOMPARE(popup->entries().size(), 3);
        popup->activate(2);
    });
    QAction* chosen = QmlMenu::Exec(&menu, host.mapToGlobal(QPoint{10, 10}), &host);
    QCOMPARE(chosen, second);
    QCOMPARE(triggered.count(), 1);
    QCOMPARE(menu_triggered.count(), 1);
    QCOMPARE(shown.count(), 1);
}

void QmlMenuUiTest::escapeClosesWithoutTriggering() {
    QWidget host;
    host.show();
    QVERIFY(QTest::qWaitForWindowExposed(&host, 1000));
    QMenu menu;
    QAction* only = menu.addAction(QStringLiteral("Only"));
    QSignalSpy triggered{only, &QAction::triggered};
    QSignalSpy hidden{&menu, &QMenu::aboutToHide};

    QTimer::singleShot(50, [] {
        QmlMenuPopup* popup = ActivePopup();
        QVERIFY(popup != nullptr);
        popup->activateWindow();
        QVERIFY(QTest::qWaitForWindowActive(popup));
        QTest::keyClick(popup, Qt::Key_Escape);
    });
    QCOMPARE(QmlMenu::Exec(&menu, host.mapToGlobal(QPoint{10, 10}), &host),
             static_cast<QAction*>(nullptr));
    QCOMPARE(triggered.count(), 0);
    QCOMPARE(hidden.count(), 1);
}

void QmlMenuUiTest::submenuOpensAndTriggersLeaf() {
    QWidget host;
    host.show();
    QVERIFY(QTest::qWaitForWindowExposed(&host, 1000));
    QMenu menu;
    QMenu* sub = menu.addMenu(QStringLiteral("&More"));
    QAction* leaf = sub->addAction(QStringLiteral("&Leaf"));
    QSignalSpy triggered{leaf, &QAction::triggered};
    QSignalSpy parent_triggered{&menu, &QMenu::triggered};

    QTimer::singleShot(50, [] {
        QmlMenuPopup* popup = ActivePopup();
        QVERIFY(popup != nullptr);
        popup->openSubmenu(0, 0, 24, true);
        QTimer::singleShot(50, [] {
            QmlMenuPopup* child = ActivePopup();
            QVERIFY(child != nullptr);
            QVERIFY(child->activateMnemonic(QStringLiteral("l")));
        });
    });
    QCOMPARE(QmlMenu::Exec(&menu, host.mapToGlobal(QPoint{10, 10}), &host), leaf);
    QCOMPARE(triggered.count(), 1);
    QCOMPARE(parent_triggered.count(), 1);
}

void QmlMenuUiTest::settingsFrameDestroysWithoutContextErrors() {
    QStringList warnings;
    auto* previous = qInstallMessageHandler(CaptureWarnings);
    captured_warnings = &warnings;
    {
        QDialog dialog;
        auto* frame = new ConfigurationShared::SettingsFrame(&dialog, nullptr, nullptr, false);
        frame->SetCategories(
            {{QStringLiteral("General"), {{QStringLiteral("General"), nullptr}}}});
        dialog.resize(640, 480);
        dialog.show();
        QApplication::processEvents();
        frame->RefreshPalette();
        QApplication::processEvents();
        dialog.close();
    }
    captured_warnings = nullptr;
    qInstallMessageHandler(previous);

    QStringList errors;
    for (const QString& warning : warnings) {
        if (warning.contains(QStringLiteral("of null")) ||
            warning.contains(QStringLiteral("ReferenceError"))) {
            errors.push_back(warning);
        }
    }
    QVERIFY2(errors.isEmpty(), qPrintable(errors.join(QLatin1Char('\n'))));
}

void QmlMenuUiTest::statusItemsBehaveLikeWidgets() {
    QWidget host;
    auto* bar = new QmlStatusBar{&host};
    StatusItem* button = bar->AddItem(StatusItem::Button, QStringLiteral("GPUStatusBarButton"),
                                      QStringLiteral("gpu"));
    StatusItem* label = bar->AddItem(StatusItem::Label, QStringLiteral("label"));
    host.resize(640, 120);
    host.show();
    QVERIFY(QTest::qWaitForWindowExposed(&host, 1000));
    QCOMPARE(bar->status(), QQuickWidget::Ready);
    QCOMPARE(bar->items().size(), 2);
    QCOMPARE(button->textColor().alpha(), 0);
    QCOMPARE(bar->gpuAccurateColor().alpha(), 0);
    QCOMPARE(bar->gpuAccurateText().alpha(), 0);
    button->setTextColor(QColor{});
    QCOMPARE(button->textColor().alpha(), 0);
    bar->SetBadgeColors(QColor{}, QColor{}, QColor{});
    QCOMPARE(bar->gpuFastColor().alpha(), 0);

    QSignalSpy clicked{button, &StatusItem::clicked};
    button->click();
    QCOMPARE(clicked.count(), 1);
    QVERIFY(!button->isChecked());
    button->setCheckable(true);
    button->click();
    QVERIFY(button->isChecked());
    button->setDisabled(true);
    button->click();
    QCOMPARE(clicked.count(), 2);

    QSignalSpy menu{label, &StatusItem::customContextMenuRequested};
    label->requestContextMenu(3, 4);
    QCOMPARE(menu.count(), 1);
    QCOMPARE(menu.first().first().toPoint(), QPoint(3, 4));

    label->setText(QStringLiteral("60 FPS"));
    QCOMPARE(label->text(), QStringLiteral("60 FPS"));
    label->hide();
    QVERIFY(label->isHidden());
    label->clear();
    QVERIFY(label->text().isEmpty());
}

void QmlMenuUiTest::statusBarMessagesExpire() {
    QWidget host;
    auto* bar = new QmlStatusBar{&host};
    QSignalSpy changed{bar, &QmlStatusBar::messageChanged};
    bar->showMessage(QStringLiteral("State saved"), 50);
    QCOMPARE(bar->currentMessage(), QStringLiteral("State saved"));
    QTRY_VERIFY_WITH_TIMEOUT(bar->currentMessage().isEmpty(), 1000);
    QCOMPARE(changed.count(), 2);
    bar->showMessage(QStringLiteral("Busy"));
    QTest::qWait(80);
    QCOMPARE(bar->currentMessage(), QStringLiteral("Busy"));
}

void QmlMenuUiTest::sliderPopupClampsAndEmits() {
    QWidget host;
    QmlSliderPopup popup{&host};
    QCOMPARE(popup.status(), QQuickWidget::Ready);
    popup.setMaximum(200);
    QSignalSpy changed{&popup, &QmlSliderPopup::valueChanged};
    popup.setValue(250);
    QCOMPARE(popup.value(), 200);
    popup.setValue(200);
    QCOMPARE(changed.count(), 1);
    popup.userSetValue(-5);
    QCOMPARE(popup.value(), 0);
    QCOMPARE(changed.count(), 2);
}

int main(int argc, char** argv) {
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM")) {
        qputenv("QT_QPA_PLATFORM", "offscreen");
    }
    if (qEnvironmentVariableIsEmpty("QT_QUICK_BACKEND")) {
        qputenv("QT_QUICK_BACKEND", "software");
    }
    QApplication app{argc, argv};
    QmlMenuUiTest test;
    return QTest::qExec(&test, argc, argv);
}
