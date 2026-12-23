// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/util/title_bar.h"

#include <QGuiApplication>
#include <QImage>
#include <QPalette>
#include <QPixmap>
#include <QQuickImageProvider>
#include <QQuickItem>
#include <QQmlContext>
#include <QUrl>
#include <QWindow>

#include "qt_common/icons.h"
#include "yuzu/configuration/settings_theme.h"

namespace {

class ThemeIconProvider final : public QQuickImageProvider {
public:
    explicit ThemeIconProvider(QWidget* window)
        : QQuickImageProvider{QQuickImageProvider::Image}, window_{window} {}

    QImage requestImage(const QString& id, QSize* size, const QSize& requested) override {
        const QString name = id.section(QLatin1Char('?'), 0, 0);
        const int pixels = requested.isValid() && requested.width() > 0 ? requested.width() : 16;
        QPixmap pixmap;
        if (name == QStringLiteral("window-icon")) {
            pixmap = window_->windowIcon().pixmap(QSize{pixels, pixels});
        } else {
            pixmap = QtCommon::Icons::Pixmap(
                name, pixels, QGuiApplication::palette().color(QPalette::Text));
        }
        if (size != nullptr) {
            *size = pixmap.size();
        }
        return pixmap.toImage();
    }

private:
    QWidget* window_;
};

}

TitleBarController::TitleBarController(QWidget* window, QObject* parent)
    : QObject{parent}, window_{window} {}

QString TitleBarController::title() const {
    return window_->windowTitle();
}

bool TitleBarController::maximized() const {
    return window_->isMaximized();
}

bool TitleBarController::hasWindowIcon() const {
    return !window_->windowIcon().isNull();
}

bool TitleBarController::canMinimize() const {
    return window_->windowFlags().testFlag(Qt::WindowMinimizeButtonHint);
}

bool TitleBarController::canMaximize() const {
    return window_->windowFlags().testFlag(Qt::WindowMaximizeButtonHint);
}

bool TitleBarController::canClose() const {
    return window_->windowFlags().testFlag(Qt::WindowCloseButtonHint);
}

void TitleBarController::minimize() {
    window_->showMinimized();
}

void TitleBarController::toggleMaximize() {
    if (!canMaximize()) {
        return;
    }
    if (window_->isMaximized()) {
        window_->showNormal();
    } else {
        window_->showMaximized();
    }
}

void TitleBarController::close() {
    window_->close();
}

void TitleBarController::startMove() {
    if (auto* handle = window_->windowHandle()) {
        handle->startSystemMove();
    }
}

void TitleBarController::NotifyChanged() {
    emit changed();
}

TitleBar::TitleBar(QWidget* window, QWidget* parent)
    : QQuickWidget{parent}, window_{window}, theme_{new SettingsTheme{this}},
      controller_{new TitleBarController{window, this}} {
    setObjectName(QStringLiteral("titleBar"));
    setClearColor(Qt::transparent);
    setAttribute(Qt::WA_TranslucentBackground);
    setResizeMode(QQuickWidget::SizeRootObjectToView);
    engine()->addImageProvider(QStringLiteral("themeicon"), new ThemeIconProvider{window});
    rootContext()->setContextProperty(QStringLiteral("theme"), theme_);
    rootContext()->setContextProperty(QStringLiteral("titleBar"), controller_);
    setSource(QUrl{QStringLiteral("qrc:/qml/TitleBar.qml")});
    if (QQuickItem* root = rootObject()) {
        setFixedHeight(qRound(root->implicitHeight()));
    }
    window_->installEventFilter(this);
    RefreshTheme();
}

void TitleBar::RefreshTheme() {
    theme_->Update(qApp->palette());
    if (QQuickItem* root = rootObject()) {
        root->setProperty("revision", root->property("revision").toInt() + 1);
    }
}

bool TitleBar::eventFilter(QObject* watched, QEvent* event) {
    if (watched == window_) {
        switch (event->type()) {
        case QEvent::WindowTitleChange:
        case QEvent::WindowIconChange:
        case QEvent::WindowStateChange:
            controller_->NotifyChanged();
            break;
        default:
            break;
        }
    }
    return QQuickWidget::eventFilter(watched, event);
}
