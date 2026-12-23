// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QPoint>
#include <QWidget>

class QLabel;
class QToolButton;

inline constexpr int TitleBarCornerRadius = 8;

class TitleBar : public QWidget {
    Q_OBJECT

public:
    explicit TitleBar(QWidget* window, QWidget* parent = nullptr);

protected:
    void paintEvent(QPaintEvent* event) override;
    void mousePressEvent(QMouseEvent* event) override;
    void mouseMoveEvent(QMouseEvent* event) override;
    void mouseReleaseEvent(QMouseEvent* event) override;
    void mouseDoubleClickEvent(QMouseEvent* event) override;
    void resizeEvent(QResizeEvent* event) override;
    bool eventFilter(QObject* watched, QEvent* event) override;

private:
    QToolButton* CreateButton(const QString& icon_name, const QString& text);
    int IconPixels(const QString& icon_name) const;
    void UpdateTitleText();
    void UpdateWindowIcon();
    void UpdateMaximizeButton();
    void ToggleMaximize();

    QWidget* window_widget{};
    QLabel* icon_label{};
    QLabel* title_label{};
    QToolButton* minimize_button{};
    QToolButton* maximize_button{};
    QToolButton* close_button{};
    bool dragging{};
    bool can_maximize{};
    QPoint drag_offset;
};
