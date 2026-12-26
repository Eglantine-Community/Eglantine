// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2022 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <array>
#include <memory>

#include <QStringList>
#include <QVariantList>

#include "qt_common/config/qt_config.h"
#include "yuzu/configuration/input_profiles.h"
#include "yuzu/util/qml_panel.h"

namespace Core {
class System;
}

class ConfigureInputPerGame : public QmlPanel {
    Q_OBJECT

    Q_PROPERTY(QStringList profileOptions READ profileOptions CONSTANT)
    Q_PROPERTY(QVariantList selections READ selections NOTIFY selectionsChanged)

public:
    static constexpr std::size_t PlayerCount = 8;

    explicit ConfigureInputPerGame(Core::System& system_, QtConfig* config_,
                                   QWidget* parent = nullptr);
    ~ConfigureInputPerGame() override;

    void ApplyConfiguration();

    [[nodiscard]] QStringList profileOptions() const {
        return profile_options;
    }
    [[nodiscard]] QVariantList selections() const;

    Q_INVOKABLE void setSelection(int player_index, int option_index);

signals:
    void selectionsChanged();

private:
    void LoadConfiguration();
    void SaveConfiguration();

    std::unique_ptr<InputProfiles> profiles;
    QStringList profile_options;
    std::array<int, PlayerCount> selected{};

    Core::System& system;
    QtConfig* config;
};
