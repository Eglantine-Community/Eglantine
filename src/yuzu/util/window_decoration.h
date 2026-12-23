// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QObject>

class QWidget;
class QEvent;

namespace WindowChrome {
bool HandleResizeEvent(QWidget* window, QEvent* event);
void AttachRoundedBackground(QWidget* window);
void PrepareWindow(QWidget* window);
void ApplyRoundedCorners(QWidget* window);
}

class WindowDecoration : public QObject {
    Q_OBJECT

public:
    explicit WindowDecoration(QObject* parent = nullptr);
    static void Install();

protected:
    bool eventFilter(QObject* watched, QEvent* event) override;

private:
    bool CanDecorate(QWidget* window) const;
    void Decorate(QWidget* window);
    void UpdateTitleBarGeometry(QWidget* window);
};
