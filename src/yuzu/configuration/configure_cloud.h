// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <memory>

#include <QWidget>

class QLabel;
class QListWidget;
class QPushButton;

namespace Core::Cloud {
class Manager;
}

/// Settings page for plain backups: this PC's own saves copied to a location you own, with no
/// shared profile and no lock.
class ConfigureCloud : public QWidget {
    Q_OBJECT

public:
    explicit ConfigureCloud(QWidget* parent = nullptr);
    ~ConfigureCloud() override;

private:
    void changeEvent(QEvent* event) override;

    void RetranslateUI();
    void Refresh();
    void AddBackup();
    void RemoveSelected();
    void ShowContextMenu(const QPoint& pos);
    void EditSelected();
    void ManageSelected();
    void UpdateControls();

    std::unique_ptr<Core::Cloud::Manager> manager;
    QListWidget* list;
    QPushButton* add_button;
    QPushButton* remove_button;
    QLabel* hint;
};
