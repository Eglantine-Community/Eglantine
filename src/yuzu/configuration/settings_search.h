// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <vector>
#include <QObject>
#include <QPointer>
#include <QString>

class QLineEdit;
class QListWidget;
class QListWidgetItem;
class QStackedWidget;
class QTabWidget;
class QWidget;

class SettingsSearch : public QObject {
    Q_OBJECT

public:
    explicit SettingsSearch(QLineEdit* edit, QListWidget* categories, QStackedWidget* stack);
    ~SettingsSearch() override;

    void Clear();

protected:
    bool eventFilter(QObject* watched, QEvent* event) override;

private:
    struct Entry {
        QString title;
        QString details;
        QString location;
        QPointer<QWidget> widget;
        int category{};
    };

    void CollectEntries();
    void CollectPage(QWidget* page, const QString& location, int category);
    void Update(const QString& text);
    void Open(const QListWidgetItem* item);

    QLineEdit* edit;
    QListWidget* categories;
    QStackedWidget* stack;
    QListWidget* results;
    std::vector<Entry> entries;
};
