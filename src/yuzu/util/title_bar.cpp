// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/util/title_bar.h"

#include <QEvent>
#include <QHBoxLayout>
#include <QIcon>
#include <QLabel>
#include <QMouseEvent>
#include <QPainter>
#include <QPainterPath>
#include <QStyle>
#include <QToolButton>
#include <QWindow>

#include "qt_common/icons.h"

namespace {
constexpr int IconTitleSpacing = 8;
}

TitleBar::TitleBar(QWidget* window, QWidget* parent) : QWidget{parent}, window_widget{window} {
    setObjectName(QStringLiteral("titleBar"));
    setAttribute(Qt::WA_StyledBackground, true);
    setSizePolicy(QSizePolicy::Preferred, QSizePolicy::Fixed);

    auto* layout = new QHBoxLayout(this);
    layout->setContentsMargins(6, 3, 6, 3);
    layout->setSpacing(2);

    icon_label = new QLabel(this);
    icon_label->setObjectName(QStringLiteral("titleBarIcon"));
    title_label = new QLabel(this);
    title_label->setObjectName(QStringLiteral("titleBarTitle"));
    title_label->setSizePolicy(QSizePolicy::Ignored, QSizePolicy::Preferred);

    minimize_button = CreateButton(QStringLiteral("minus"), tr("Minimize"));
    minimize_button->setObjectName(QStringLiteral("titleBarMinimizeButton"));
    maximize_button = CreateButton(QStringLiteral("square"), tr("Maximize"));
    maximize_button->setObjectName(QStringLiteral("titleBarMaximizeButton"));
    close_button = CreateButton(QStringLiteral("close"), tr("Close"));
    close_button->setObjectName(QStringLiteral("titleBarCloseButton"));

    const Qt::WindowFlags window_flags = window_widget->windowFlags();
    minimize_button->setVisible(window_flags.testFlag(Qt::WindowMinimizeButtonHint));
    maximize_button->setVisible(window_flags.testFlag(Qt::WindowMaximizeButtonHint));
    close_button->setVisible(window_flags.testFlag(Qt::WindowCloseButtonHint));
    can_maximize = window_flags.testFlag(Qt::WindowMaximizeButtonHint);

    layout->addWidget(icon_label);
    layout->addSpacing(IconTitleSpacing);
    layout->addWidget(title_label, 1);
    layout->addWidget(minimize_button);
    layout->addWidget(maximize_button);
    layout->addWidget(close_button);

    connect(minimize_button, &QToolButton::clicked, window_widget, &QWidget::showMinimized);
    connect(maximize_button, &QToolButton::clicked, this, &TitleBar::ToggleMaximize);
    connect(close_button, &QToolButton::clicked, window_widget, &QWidget::close);

    window_widget->installEventFilter(this);
    title_label->installEventFilter(this);
    UpdateWindowIcon();
    UpdateTitleText();
    UpdateMaximizeButton();
}

QToolButton* TitleBar::CreateButton(const QString& icon_name, const QString& text) {
    auto* button = new QToolButton(this);
    button->setProperty("titleBarButton", true);
    button->setAutoRaise(true);
    button->setFocusPolicy(Qt::NoFocus);
    button->setToolButtonStyle(Qt::ToolButtonIconOnly);
    const int icon_size = IconPixels(icon_name);
    const int base = style()->pixelMetric(QStyle::PM_SmallIconSize, nullptr, this);
    button->setFixedSize(base + base / 2, base + base / 2);
    button->setIcon(QtCommon::Icons::Get(icon_name));
    button->setIconSize(QSize(icon_size, icon_size));
    button->setAccessibleName(text);
    button->setToolTip(text);
    return button;
}

int TitleBar::IconPixels(const QString& icon_name) const {
    const int base = style()->pixelMetric(QStyle::PM_SmallIconSize, nullptr, this);
    constexpr int target_ink_height = 10;
    constexpr int view_box = 24;
    const auto fit = [&](int ink_units) {
        return qMax(base / 2, target_ink_height * view_box / ink_units);
    };
    if (icon_name == QStringLiteral("square")) {
        return fit(20);
    }
    if (icon_name == QStringLiteral("copy")) {
        return fit(22);
    }
    if (icon_name == QStringLiteral("close")) {
        return fit(14);
    }
    return base;
}

void TitleBar::UpdateTitleText() {
    const QString title = window_widget->windowTitle();
    const int available = title_label->width();
    const QString text =
        available > 0 ? title_label->fontMetrics().elidedText(title, Qt::ElideRight, available)
                      : title;
    if (title_label->text() != text) {
        title_label->setText(text);
    }
}

void TitleBar::UpdateWindowIcon() {
    const QIcon icon = window_widget->windowIcon();
    const int icon_size = style()->pixelMetric(QStyle::PM_SmallIconSize, nullptr, this);
    icon_label->setPixmap(icon.pixmap(QSize(icon_size, icon_size), devicePixelRatioF()));
    icon_label->setVisible(!icon.isNull());
}

void TitleBar::UpdateMaximizeButton() {
    const bool maximized = window_widget->isMaximized();
    const QString icon_name = maximized ? QStringLiteral("copy") : QStringLiteral("square");
    const int icon_size = IconPixels(icon_name);
    maximize_button->setIcon(QtCommon::Icons::Get(icon_name));
    maximize_button->setIconSize(QSize(icon_size, icon_size));
    const QString text = maximized ? tr("Restore") : tr("Maximize");
    maximize_button->setAccessibleName(text);
    maximize_button->setToolTip(text);
}

void TitleBar::ToggleMaximize() {
    if (!can_maximize) {
        return;
    }
    if (window_widget->isMaximized()) {
        window_widget->showNormal();
    } else {
        window_widget->showMaximized();
    }
}

void TitleBar::paintEvent(QPaintEvent*) {
    QPainter painter(this);
    painter.setRenderHint(QPainter::Antialiasing, true);
    const int radius =
        (!window()->isMaximized() && !window()->isFullScreen()) ? TitleBarCornerRadius : 0;
    QPainterPath path;
    path.moveTo(0, height());
    path.lineTo(0, radius);
    path.quadTo(0, 0, radius, 0);
    path.lineTo(width() - radius, 0);
    path.quadTo(width(), 0, width(), radius);
    path.lineTo(width(), height());
    path.closeSubpath();
    painter.fillPath(path, palette().color(QPalette::Window));
}

void TitleBar::mousePressEvent(QMouseEvent* event) {
    if (event->button() != Qt::LeftButton) {
        QWidget::mousePressEvent(event);
        return;
    }
    if (auto* handle = window_widget->windowHandle(); handle && handle->startSystemMove()) {
        event->accept();
        return;
    }
    dragging = true;
    drag_offset = event->globalPosition().toPoint() - window_widget->pos();
    event->accept();
}

void TitleBar::mouseMoveEvent(QMouseEvent* event) {
    if (dragging && (event->buttons() & Qt::LeftButton)) {
        window_widget->move(event->globalPosition().toPoint() - drag_offset);
        event->accept();
        return;
    }
    QWidget::mouseMoveEvent(event);
}

void TitleBar::mouseReleaseEvent(QMouseEvent* event) {
    dragging = false;
    QWidget::mouseReleaseEvent(event);
}

void TitleBar::mouseDoubleClickEvent(QMouseEvent* event) {
    if (event->button() == Qt::LeftButton) {
        ToggleMaximize();
        event->accept();
        return;
    }
    QWidget::mouseDoubleClickEvent(event);
}

void TitleBar::resizeEvent(QResizeEvent* event) {
    QWidget::resizeEvent(event);
    UpdateTitleText();
}

bool TitleBar::eventFilter(QObject* watched, QEvent* event) {
    if (watched == title_label && event->type() == QEvent::Resize) {
        UpdateTitleText();
    }
    if (watched == window_widget) {
        switch (event->type()) {
        case QEvent::WindowTitleChange:
            UpdateTitleText();
            break;
        case QEvent::WindowIconChange:
            UpdateWindowIcon();
            break;
        case QEvent::WindowStateChange:
            UpdateMaximizeButton();
            break;
        default:
            break;
        }
    }
    return QWidget::eventFilter(watched, event);
}
