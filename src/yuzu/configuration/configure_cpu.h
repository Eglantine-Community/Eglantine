// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <functional>
#include <memory>
#include <vector>

#include <QVariantList>

#include "yuzu/configuration/qml_tab.h"

namespace Core {
class System;
}

namespace ConfigurationShared {
class Builder;
class SettingRow;
}

class ConfigureCpu : public ConfigurationShared::QmlTab {
    Q_OBJECT

    Q_PROPERTY(QVariantList backendRows READ backendRows CONSTANT)
    Q_PROPERTY(QVariantList generalRows READ generalRows CONSTANT)
    Q_PROPERTY(bool showBackend READ showBackend CONSTANT)

public:
    explicit ConfigureCpu(const Core::System& system_,
                          std::shared_ptr<std::vector<ConfigurationShared::Tab*>> group,
                          const ConfigurationShared::Builder& builder, QWidget* parent = nullptr);
    ~ConfigureCpu() override;

    void ApplyConfiguration() override;
    void SetConfiguration() override;

    [[nodiscard]] QVariantList backendRows() const;
    [[nodiscard]] QVariantList generalRows() const;
    [[nodiscard]] bool showBackend() const;

private:
    void Setup(const ConfigurationShared::Builder& builder);

    const Core::System& system;
    std::vector<std::function<void(bool)>> apply_funcs;
    std::vector<ConfigurationShared::SettingRow*> backend_rows;
    std::vector<ConfigurationShared::SettingRow*> general_rows;
};
