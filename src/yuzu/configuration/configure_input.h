// SPDX-FileCopyrightText: Copyright 2025 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2016 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <array>
#include <memory>

#include <QList>
#include <QVariantList>
#include <QWidget>

namespace Core {
class System;
}

namespace InputCommon {
class InputSubsystem;
}

class ConfigureInputAdvanced;
class ConfigureInputPlayer;
class InputProfiles;

void OnDockedModeChanged(bool last_state, bool new_state, Core::System& system);

class ConfigureInput : public QWidget {
    Q_OBJECT

    Q_PROPERTY(bool consoleDocked READ consoleDocked WRITE setConsoleDocked NOTIFY consoleSettingsChanged)
    Q_PROPERTY(bool consoleModeLocked READ consoleModeLocked NOTIFY consoleSettingsChanged)
    Q_PROPERTY(bool vibrationEnabled READ vibrationEnabled WRITE setVibrationEnabled NOTIFY consoleSettingsChanged)
    Q_PROPERTY(bool motionEnabled READ motionEnabled WRITE setMotionEnabled NOTIFY consoleSettingsChanged)
    Q_PROPERTY(QVariantList connectedPlayers READ connectedPlayers NOTIFY connectedPlayersChanged)

public:
    explicit ConfigureInput(Core::System& system_, QWidget* parent = nullptr);
    ~ConfigureInput() override;

    void Initialize(InputCommon::InputSubsystem* input_subsystem_, std::size_t max_players = 8);

    void ApplyConfiguration();

    QList<QWidget*> GetSubTabs() const;

    [[nodiscard]] bool consoleDocked() const {
        return console_docked_;
    }
    void setConsoleDocked(bool docked);
    [[nodiscard]] bool consoleModeLocked() const {
        return console_mode_locked_;
    }
    [[nodiscard]] bool vibrationEnabled() const {
        return vibration_enabled_;
    }
    void setVibrationEnabled(bool enabled);
    [[nodiscard]] bool motionEnabled() const {
        return motion_enabled_;
    }
    void setMotionEnabled(bool enabled);
    [[nodiscard]] QVariantList connectedPlayers() const;

    Q_INVOKABLE void setPlayerConnected(int player_index, bool connected);
    Q_INVOKABLE void restoreConsoleDefaults();
    Q_INVOKABLE void openVibrationDialog();
    Q_INVOKABLE void openMotionDialog();

signals:
    void consoleSettingsChanged();
    void connectedPlayersChanged();

private:
    void UpdateDockedState(bool is_handheld);
    void UpdateAllInputDevices();
    void UpdateAllInputProfiles(std::size_t player_index);
    void PropagatePlayerNumberChanged(std::size_t player_index, bool checked,
                                      bool reconnect_current = false);
    void SetConnectedFlag(std::size_t player_index, bool checked);

    void LoadConfiguration();
    void LoadPlayerControllerIndices();

    std::unique_ptr<InputProfiles> profiles;

    std::array<ConfigureInputPlayer*, 8> player_controllers{};
    ConfigureInputAdvanced* advanced = nullptr;
    InputCommon::InputSubsystem* input_subsystem = nullptr;

    std::size_t max_players = 8;
    bool console_docked_ = true;
    bool console_mode_locked_ = false;
    bool vibration_enabled_ = true;
    bool motion_enabled_ = true;
    std::array<bool, 8> connected_flags_{};

    Core::System& system;
};
