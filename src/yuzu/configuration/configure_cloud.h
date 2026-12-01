// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <memory>
#include <QWidget>

#include "core/cloud/config.h"

class QLabel;
class QListWidget;
class QPushButton;

namespace Core {
class System;
}

namespace Core::Cloud {
class Manager;
}

/// Settings page: the cloud folders this PC is linked to.
///
/// Adding a folder also makes the Switch account its saves belong to, so the page is disabled
/// while a game is running rather than changing the account list underneath it.
class ConfigureCloud : public QWidget {
    Q_OBJECT

public:
    explicit ConfigureCloud(Core::System& system, QWidget* parent = nullptr);
    ~ConfigureCloud() override;

private:
    void changeEvent(QEvent* event) override;

    void RetranslateUI();
    void Refresh();
    void AddFolder();
    void RemoveSelected();
    void EnsureLocalAccount(const Core::Cloud::CloudProfileLink& link);
    void UpdateControls();

    Core::System& system;
    std::unique_ptr<Core::Cloud::Manager> manager;

    QListWidget* list;
    QPushButton* add_button;
    QPushButton* remove_button;
    QLabel* hint;
};
