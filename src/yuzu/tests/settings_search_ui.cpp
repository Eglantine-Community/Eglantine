// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <QCheckBox>
#include <QComboBox>
#include <QHBoxLayout>
#include <QLabel>
#include <QLineEdit>
#include <QListWidget>
#include <QScrollArea>
#include <QScrollBar>
#include <QStackedWidget>
#include <QTabWidget>
#include <QTest>
#include <QVBoxLayout>

#include "settings_search_ui.h"
#include "yuzu/configuration/settings_search.h"

namespace {

struct Window {
    Window() {
        auto* const layout = new QHBoxLayout(&root);
        layout->addWidget(edit);
        layout->addWidget(categories);
        layout->addWidget(stack);
        categories->addItems({QStringLiteral("Graphics"), QStringLiteral("Audio")});

        auto* const graphics = new QTabWidget;
        auto* const basic = new QWidget;
        auto* const basic_layout = new QVBoxLayout(basic);
        vsync = new QCheckBox(QStringLiteral("Use &VSync"));
        vsync->setToolTip(QStringLiteral("Prevents tearing"));
        basic_layout->addWidget(vsync);
        hidden = new QCheckBox(QStringLiteral("Unsupported extension"));
        basic_layout->addWidget(hidden);
        hidden->hide();
        graphics->addTab(basic, QStringLiteral("Basic"));

        nested = new QTabWidget;
        nested->addTab(new QWidget, QStringLiteral("First"));
        auto* const second = new QWidget;
        deep = new QCheckBox(QStringLiteral("Deep option"), second);
        nested->addTab(second, QStringLiteral("Second"));
        graphics->addTab(nested, QStringLiteral("Nested"));
        stack->addWidget(graphics);

        audio = new QTabWidget;
        audio->addTab(new QWidget, QStringLiteral("Input"));
        scroll = new QScrollArea;
        scroll->setWidgetResizable(true);
        auto* const output = new QWidget;
        auto* const output_layout = new QVBoxLayout(output);
        output_layout->addSpacing(3000);
        auto* const row = new QWidget;
        auto* const row_layout = new QHBoxLayout(row);
        row_layout->addWidget(new QLabel(QStringLiteral("Output engine:")));
        engine = new QComboBox;
        row_layout->addWidget(engine);
        output_layout->addWidget(row);
        scroll->setWidget(output);
        audio->addTab(scroll, QStringLiteral("Output"));
        stack->addWidget(audio);

        QObject::connect(categories, &QListWidget::currentRowChanged, stack,
                         &QStackedWidget::setCurrentIndex);
        search = new SettingsSearch(edit, categories, stack);
        categories->setCurrentRow(0);
        results = stack->findChild<QListWidget*>(QStringLiteral("settingsSearchResults"));
        root.resize(700, 400);
        root.show();
        root.activateWindow();
        edit->setFocus();
    }

    QWidget root;
    QLineEdit* edit = new QLineEdit;
    QListWidget* categories = new QListWidget;
    QStackedWidget* stack = new QStackedWidget;
    SettingsSearch* search{};
    QListWidget* results{};
    QTabWidget* audio{};
    QTabWidget* nested{};
    QScrollArea* scroll{};
    QCheckBox* vsync{};
    QCheckBox* hidden{};
    QCheckBox* deep{};
    QComboBox* engine{};
};

}

void SettingsSearchUiTest::findsSettingsAcrossPages() {
    Window window;
    QTest::keyClicks(window.edit, QStringLiteral("vsync"));
    QCOMPARE(window.stack->currentWidget(), window.results);
    QCOMPARE(window.results->count(), 1);
    QCOMPARE(window.results->item(0)->text(), QStringLiteral("Use VSync\nGraphics > Basic"));

    window.edit->setText(QStringLiteral("TEARING"));
    QCOMPARE(window.results->count(), 1);
    window.edit->setText(QStringLiteral("engine audio"));
    QCOMPARE(window.results->count(), 1);
    QCOMPARE(window.results->item(0)->text(), QStringLiteral("Output engine\nAudio > Output"));

    window.edit->setText(QStringLiteral("nothing like this"));
    QCOMPARE(window.results->count(), 1);
    QCOMPARE(window.results->item(0)->flags(), Qt::NoItemFlags);
    QTest::keyClick(window.edit, Qt::Key_Return);
    QCOMPARE(window.stack->currentWidget(), window.results);
}

void SettingsSearchUiTest::enterOpensTheSettingAndFocusesItsControl() {
    Window window;
    QVERIFY(QTest::qWaitForWindowExposed(&window.root));
    QTest::keyClicks(window.edit, QStringLiteral("output engine"));
    QTest::keyClick(window.edit, Qt::Key_Return);
    QCOMPARE(window.categories->currentRow(), 1);
    QCOMPARE(window.stack->currentIndex(), 1);
    QCOMPARE(window.audio->currentIndex(), 1);
    QVERIFY(window.edit->text().isEmpty());
    QCOMPARE(window.root.focusWidget(), window.engine);
    QTRY_VERIFY(window.scroll->verticalScrollBar()->value() > 0);
    QTRY_VERIFY(!window.engine->visibleRegion().isEmpty());
}

void SettingsSearchUiTest::nestedTabsAreOpened() {
    Window window;
    window.edit->setText(QStringLiteral("deep"));
    QCOMPARE(window.results->count(), 1);
    QTest::keyClick(window.edit, Qt::Key_Down);
    QTest::keyClick(window.results, Qt::Key_Return);
    QCOMPARE(window.stack->currentIndex(), 0);
    QCOMPARE(window.nested->currentIndex(), 1);
    QVERIFY(window.deep->isVisible());
}

void SettingsSearchUiTest::hiddenSettingsAreSkipped() {
    Window window;
    window.edit->setText(QStringLiteral("unsupported"));
    QCOMPARE(window.results->item(0)->flags(), Qt::NoItemFlags);
}

void SettingsSearchUiTest::escapeRestoresThePage() {
    Window window;
    window.categories->setCurrentRow(1);
    QTest::keyClicks(window.edit, QStringLiteral("vsync"));
    QCOMPARE(window.stack->currentWidget(), window.results);
    QTest::keyClick(window.edit, Qt::Key_Escape);
    QCOMPARE(window.stack->currentIndex(), 1);
    QVERIFY(window.root.isVisible());

    QTest::keyClicks(window.edit, QStringLiteral("vsync"));
    window.categories->setCurrentRow(0);
    QCOMPARE(window.stack->currentIndex(), 0);
    QVERIFY(window.edit->text().isEmpty());
}
