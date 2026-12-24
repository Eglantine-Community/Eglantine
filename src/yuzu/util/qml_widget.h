// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QString>
#include <QUrl>
#include <QWidget>

class QEvent;
class QQuickWidget;
class SettingsTheme;

class QmlWidget : public QWidget {
    Q_OBJECT

public:
    explicit QmlWidget(QWidget* parent);
    ~QmlWidget() override;

    [[nodiscard]] QQuickWidget* View() const {
        return view;
    }

protected:
    void Expose(const QString& name, QObject* object);
    void LoadQml(const QUrl& source);
    void changeEvent(QEvent* event) override;

private:
    void RefreshPalette();

    SettingsTheme* theme;
    QQuickWidget* view;
};
