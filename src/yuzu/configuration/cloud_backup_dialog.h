// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QDialog>

#include "core/cloud/provider.h"

class CloudProviderForm;

/// Adds a plain backup location: the same provider form the shared profile dialog uses, without a
/// profile or a lock.
class CloudBackupDialog : public QDialog {
    Q_OBJECT

public:
    explicit CloudBackupDialog(QWidget* parent = nullptr);

    void SetConfig(const Core::Cloud::ProviderConfig& config);
    [[nodiscard]] Core::Cloud::ProviderConfig Config() const;

private:
    void Accept();

    CloudProviderForm* form;
};
