// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/util/window_decoration.h"

#include <QApplication>
#include <QColorDialog>
#include <QDialog>
#include <QDockWidget>
#include <QFileDialog>
#include <QFontDialog>
#include <QLayout>
#include <QMainWindow>
#include <QMouseEvent>
#include <QPainter>
#include <QPainterPath>
#include <QRegion>
#include <QWindow>

#include "qt_common/config/uisettings.h"
#include "yuzu/util/title_bar.h"

#ifdef _WIN32
#include <dwmapi.h>
#include <windows.h>
#ifdef _MSC_VER
#pragma comment(lib, "Dwmapi.lib")
#endif
#endif

namespace {
constexpr char DecorationProperty[] = "eglantineWindowDecoration";
constexpr char BackgroundName[] = "windowRoundedBackground";
constexpr int WindowResizeMargin = 5;
constexpr int DwmWindowCornerPreference = 33;
constexpr int DwmRoundCorner = 2;

bool resize_cursor_active{};

bool UsesClientSideRoundedCorners() {
    return QGuiApplication::platformName().startsWith(QStringLiteral("wayland"));
}

class RoundedWindowBackground final : public QWidget {
public:
    explicit RoundedWindowBackground(QWidget* window) : QWidget{window}, window{window} {
        setObjectName(QString::fromLatin1(BackgroundName));
        setAttribute(Qt::WA_TransparentForMouseEvents, true);
        window->installEventFilter(this);
    }

protected:
    bool eventFilter(QObject* watched, QEvent* event) override {
        if (watched == window && event->type() == QEvent::Resize) {
            setGeometry(window->rect());
        }
        return QWidget::eventFilter(watched, event);
    }

    void paintEvent(QPaintEvent*) override {
        QPainter painter(this);
        painter.setRenderHint(QPainter::Antialiasing, true);
        const bool rounded = !window->isMaximized() && !window->isFullScreen();
        QPainterPath path;
        if (rounded) {
            const qreal radius = TitleBarCornerRadius;
            const QRectF area = QRectF(rect()).adjusted(0.5, 0.5, -0.5, -0.5);
            path.moveTo(area.topLeft());
            path.lineTo(area.topRight());
            path.lineTo(area.right(), area.bottom() - radius);
            path.arcTo(QRectF(area.right() - 2 * radius, area.bottom() - 2 * radius,
                             2 * radius, 2 * radius),
                       0, -90);
            path.lineTo(area.left() + radius, area.bottom());
            path.arcTo(QRectF(area.left(), area.bottom() - 2 * radius,
                             2 * radius, 2 * radius),
                       270, -90);
            path.closeSubpath();
        } else {
            path.addRect(QRectF(rect()));
        }
        painter.fillPath(path, palette().color(QPalette::Window));
    }

private:
    QWidget* window;
};
}

namespace WindowChrome {

static Qt::Edges ResizeEdgesAt(const QWidget* window, const QPoint& position) {
    if (window == nullptr || window->isMaximized() || window->isFullScreen()) {
        return {};
    }
    const QRect area = window->rect();
    if (!area.contains(position)) {
        return {};
    }
    Qt::Edges edges;
    if (position.x() - area.left() < WindowResizeMargin) {
        edges |= Qt::LeftEdge;
    }
    if (area.right() - position.x() < WindowResizeMargin) {
        edges |= Qt::RightEdge;
    }
    if (position.y() - area.top() < WindowResizeMargin) {
        edges |= Qt::TopEdge;
    }
    if (area.bottom() - position.y() < WindowResizeMargin) {
        edges |= Qt::BottomEdge;
    }
    return edges;
}

static Qt::CursorShape CursorShapeForEdges(Qt::Edges edges) {
    const bool left = edges.testFlag(Qt::LeftEdge);
    const bool right = edges.testFlag(Qt::RightEdge);
    const bool top = edges.testFlag(Qt::TopEdge);
    const bool bottom = edges.testFlag(Qt::BottomEdge);
    if ((left && top) || (right && bottom)) {
        return Qt::SizeFDiagCursor;
    }
    if ((right && top) || (left && bottom)) {
        return Qt::SizeBDiagCursor;
    }
    if (left || right) {
        return Qt::SizeHorCursor;
    }
    if (top || bottom) {
        return Qt::SizeVerCursor;
    }
    return Qt::ArrowCursor;
}

static void ClearResizeCursor();

static void UpdateResizeCursor(Qt::CursorShape shape) {
    if (shape == Qt::ArrowCursor) {
        ClearResizeCursor();
        return;
    }
    if (!resize_cursor_active) {
        QGuiApplication::setOverrideCursor(shape);
        resize_cursor_active = true;
    } else if (auto* cursor = QGuiApplication::overrideCursor(); cursor && cursor->shape() != shape) {
        QGuiApplication::changeOverrideCursor(shape);
    }
}

static void ClearResizeCursor() {
    if (!resize_cursor_active) {
        return;
    }
    QGuiApplication::restoreOverrideCursor();
    resize_cursor_active = false;
}

bool HandleResizeEvent(QWidget* window, QEvent* event) {
    switch (event->type()) {
    case QEvent::MouseMove: {
        auto* mouse = static_cast<QMouseEvent*>(event);
        if (mouse->buttons() == Qt::NoButton) {
            UpdateResizeCursor(CursorShapeForEdges(
                ResizeEdgesAt(window, window->mapFromGlobal(mouse->globalPosition().toPoint()))));
        }
        return false;
    }
    case QEvent::MouseButtonPress: {
        auto* mouse = static_cast<QMouseEvent*>(event);
        if (mouse->button() == Qt::LeftButton) {
            const Qt::Edges edges =
                ResizeEdgesAt(window, window->mapFromGlobal(mouse->globalPosition().toPoint()));
            if (edges != Qt::Edges{} && window->windowHandle() &&
                window->windowHandle()->startSystemResize(edges)) {
                ClearResizeCursor();
                return true;
            }
        }
        return false;
    }
    case QEvent::Leave:
    case QEvent::WindowDeactivate:
        ClearResizeCursor();
        return false;
    default:
        return false;
    }
}

void AttachRoundedBackground(QWidget* window) {
    if (window == nullptr) {
        return;
    }
    auto* background = new RoundedWindowBackground(window);
    background->setGeometry(window->rect());
    background->lower();
}

void PrepareWindow(QWidget* window) {
    if (window != nullptr && UsesClientSideRoundedCorners() &&
        UISettings::values.custom_window_decoration.GetValue()) {
        window->setAttribute(Qt::WA_TranslucentBackground, true);
    }
}

void ApplyRoundedCorners(QWidget* window) {
    if (window == nullptr) {
        return;
    }
#ifdef _WIN32
    const int preference = DwmRoundCorner;
    DwmSetWindowAttribute(reinterpret_cast<HWND>(window->winId()), DwmWindowCornerPreference,
                          &preference, sizeof(preference));
#else
    if (UsesClientSideRoundedCorners()) {
        window->setAttribute(Qt::WA_TranslucentBackground, true);
        window->update();
        return;
    }
    if (window->isMaximized() || window->isFullScreen()) {
        window->clearMask();
        return;
    }
    QPainterPath path;
    path.addRoundedRect(QRectF(window->rect()), TitleBarCornerRadius, TitleBarCornerRadius);
    window->setMask(QRegion(path.toFillPolygon().toPolygon()));
#endif
}

}

WindowDecoration::WindowDecoration(QObject* parent) : QObject{parent} {
    qApp->installEventFilter(this);
}

void WindowDecoration::Install() {
    new WindowDecoration(qApp);
}

bool WindowDecoration::CanDecorate(QWidget* window) const {
    if (!UISettings::values.custom_window_decoration.GetValue()) {
        return false;
    }
    if (!window->isWindow() || window->property(DecorationProperty).toBool()) {
        return false;
    }
    if (window->testAttribute(Qt::WA_DontShowOnScreen)) {
        return false;
    }
    if (window->property("eglantineSkipWindowDecoration").toBool()) {
        return false;
    }
    const Qt::WindowFlags flags = window->windowFlags();
    if (flags.testFlag(Qt::FramelessWindowHint) || flags.testFlag(Qt::BypassWindowManagerHint) ||
        flags.testFlag(Qt::Popup) || flags.testFlag(Qt::ToolTip) ||
        flags.testFlag(Qt::SplashScreen)) {
        return false;
    }
    const Qt::WindowType type = window->windowType();
    if (type == Qt::Popup || type == Qt::ToolTip || type == Qt::SplashScreen ||
        type == Qt::SubWindow) {
        return false;
    }
    if (window->isFullScreen() || window->layout() == nullptr) {
        return false;
    }
    if (qobject_cast<QMainWindow*>(window) || qobject_cast<QDockWidget*>(window) ||
        qobject_cast<QFileDialog*>(window) || qobject_cast<QColorDialog*>(window) ||
        qobject_cast<QFontDialog*>(window)) {
        return false;
    }
    return true;
}

void WindowDecoration::Decorate(QWidget* window) {
    window->setProperty(DecorationProperty, true);
    WindowChrome::PrepareWindow(window);
    window->setWindowFlag(Qt::FramelessWindowHint, true);

    WindowChrome::AttachRoundedBackground(window);
    auto* title_bar = new TitleBar(window, window);
    const int bar_height = title_bar->height();

    QMargins margins = window->layout()->contentsMargins();
    margins.setTop(margins.top() + bar_height);
    window->layout()->setContentsMargins(margins);

    if (window->height() > 0 && window->minimumHeight() == window->maximumHeight()) {
        window->setMinimumHeight(window->minimumHeight() + bar_height);
        window->setMaximumHeight(window->maximumHeight() + bar_height);
    }

    UpdateTitleBarGeometry(window);
    WindowChrome::ApplyRoundedCorners(window);
}

void WindowDecoration::UpdateTitleBarGeometry(QWidget* window) {
    const auto title_bars = window->findChildren<TitleBar*>(QString(), Qt::FindDirectChildrenOnly);
    if (title_bars.isEmpty()) {
        return;
    }
    TitleBar* title_bar = title_bars.first();
    title_bar->setGeometry(0, 0, window->width(), title_bar->height());
    title_bar->raise();
}

bool WindowDecoration::eventFilter(QObject* watched, QEvent* event) {
    auto* widget = qobject_cast<QWidget*>(watched);
    QWidget* window = widget != nullptr ? widget->window() : nullptr;
    const bool decorated = window != nullptr && window->property(DecorationProperty).toBool();
    if (decorated && !QApplication::activeModalWidget() &&
        WindowChrome::HandleResizeEvent(window, event)) {
        return true;
    }
    switch (event->type()) {
    case QEvent::Polish:
        if (widget != nullptr && CanDecorate(widget)) {
            Decorate(widget);
        }
        break;
    case QEvent::Resize:
        if (widget != nullptr && !widget->isVisible() && CanDecorate(widget)) {
            widget->setAttribute(Qt::WA_PendingResizeEvent);
            return true;
        }
        if (widget != nullptr && widget->property(DecorationProperty).toBool()) {
            UpdateTitleBarGeometry(widget);
        }
        if (decorated) {
            WindowChrome::ApplyRoundedCorners(window);
        }
        break;
    case QEvent::WindowStateChange:
        if (decorated) {
            WindowChrome::ApplyRoundedCorners(window);
        }
        break;
    default:
        break;
    }
    return QObject::eventFilter(watched, event);
}
