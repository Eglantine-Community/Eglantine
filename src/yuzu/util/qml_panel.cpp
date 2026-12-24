// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/util/qml_panel.h"

#include <QEvent>
#include <QPalette>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickWidget>
#include <QVBoxLayout>

#include "yuzu/configuration/settings_theme.h"
#include "yuzu/util/theme_icon_provider.h"

QmlPanel::QmlPanel(QWidget* parent)
    : QWidget{parent}, theme{new SettingsTheme{this}}, view{new QQuickWidget{this}} {
    view->setObjectName(QStringLiteral("qmlPanelView"));
    view->setResizeMode(QQuickWidget::SizeRootObjectToView);
    view->engine()->addImageProvider(QStringLiteral("themeicon"), new ThemeIconProvider{this});
    view->rootContext()->setContextProperty(QStringLiteral("theme"), theme);
    view->rootContext()->setContextProperty(QStringLiteral("panel"), this);

    auto* layout = new QVBoxLayout(this);
    layout->setContentsMargins(0, 0, 0, 0);
    layout->addWidget(view);
    RefreshPalette();
}

QmlPanel::~QmlPanel() {
    view->setSource(QUrl{});
}

void QmlPanel::Expose(const QString& name, QObject* object) {
    view->rootContext()->setContextProperty(name, object);
}

void QmlPanel::LoadQml(const QUrl& source) {
    view->setSource(source);
}

void QmlPanel::RefreshPalette() {
    const QPalette current = palette();
    theme->Update(current);
    view->setClearColor(current.color(QPalette::Window));
}

void QmlPanel::changeEvent(QEvent* event) {
    if (event->type() == QEvent::PaletteChange ||
        event->type() == QEvent::ApplicationPaletteChange) {
        RefreshPalette();
    }
    QWidget::changeEvent(event);
}
