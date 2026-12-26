// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2016 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "yuzu/configuration/configure_input.h"

#include <memory>
#include <utility>

#include <QDialog>
#include <QList>
#include <QVariantList>

#include "common/settings.h"
#include "core/core.h"
#include "core/hle/service/am.h"
#include "core/hle/service/sm.h"
#include "hid_core/frontend/emulated_controller.h"
#include "hid_core/hid_core.h"
#include "qt_common/qt_compat.h"
#include "yuzu/configuration/configure_camera.h"
#include "yuzu/configuration/configure_debug_controller.h"
#include "yuzu/configuration/configure_input_advanced.h"
#include "yuzu/configuration/configure_input_player.h"
#include "yuzu/configuration/configure_motion_touch.h"
#include "yuzu/configuration/configure_ringcon.h"
#include "yuzu/configuration/configure_touchscreen_advanced.h"
#include "yuzu/configuration/configure_vibration.h"
#include "yuzu/configuration/input_profiles.h"

namespace {
template <typename Dialog, typename... Args>
void CallConfigureDialog(ConfigureInput& parent, Args&&... args) {
    Dialog dialog(&parent, std::forward<Args>(args)...);

    const auto res = dialog.exec();
    if (res == QDialog::Accepted) {
        dialog.ApplyConfiguration();
    }
}
}

void OnDockedModeChanged(bool last_state, bool new_state, Core::System& system) {
    if (last_state == new_state) {
        return;
    }

    if (!system.IsPoweredOn()) {
        return;
    }

    system.GetAppletManager().OperationModeChanged();
}

ConfigureInput::ConfigureInput(Core::System& system_, QWidget* parent)
    : QWidget(parent), profiles{std::make_unique<InputProfiles>()}, system{system_} {}

ConfigureInput::~ConfigureInput() = default;

void ConfigureInput::Initialize(InputCommon::InputSubsystem* input_subsystem_,
                                std::size_t max_players_) {
    input_subsystem = input_subsystem_;
    max_players = max_players_;
    const bool is_powered_on = system.IsPoweredOn();
    auto& hid_core = system.HIDCore();

    player_controllers = {
        new ConfigureInputPlayer(this, 0, this, input_subsystem, profiles.get(), hid_core,
                                 is_powered_on),
        new ConfigureInputPlayer(this, 1, this, input_subsystem, profiles.get(), hid_core,
                                 is_powered_on),
        new ConfigureInputPlayer(this, 2, this, input_subsystem, profiles.get(), hid_core,
                                 is_powered_on),
        new ConfigureInputPlayer(this, 3, this, input_subsystem, profiles.get(), hid_core,
                                 is_powered_on),
        new ConfigureInputPlayer(this, 4, this, input_subsystem, profiles.get(), hid_core,
                                 is_powered_on),
        new ConfigureInputPlayer(this, 5, this, input_subsystem, profiles.get(), hid_core,
                                 is_powered_on),
        new ConfigureInputPlayer(this, 6, this, input_subsystem, profiles.get(), hid_core,
                                 is_powered_on),
        new ConfigureInputPlayer(this, 7, this, input_subsystem, profiles.get(), hid_core,
                                 is_powered_on),
    };

    for (std::size_t i = 0; i < player_controllers.size(); ++i) {
        connect(player_controllers[i], &ConfigureInputPlayer::Connected, this,
                [this, i](bool checked) {
                    if (connected_flags_[i] != checked) {
                        PropagatePlayerNumberChanged(i, checked, false);
                    }
                });
        connect(player_controllers[i], &ConfigureInputPlayer::RefreshInputDevices, this,
                &ConfigureInput::UpdateAllInputDevices);
        connect(player_controllers[i], &ConfigureInputPlayer::RefreshInputProfiles, this,
                &ConfigureInput::UpdateAllInputProfiles, Qt::QueuedConnection);
    }
    connect(player_controllers[0], &ConfigureInputPlayer::HandheldStateChanged, this,
            [this](bool is_handheld) { UpdateDockedState(is_handheld); });

    advanced = new ConfigureInputAdvanced(hid_core, this);
    connect(advanced, &ConfigureInputAdvanced::CallDebugControllerDialog,
            [this, is_powered_on] {
                CallConfigureDialog<ConfigureDebugController>(*this, input_subsystem,
                                                              profiles.get(), system.HIDCore(),
                                                              is_powered_on);
            });
    connect(advanced, &ConfigureInputAdvanced::CallTouchscreenConfigDialog,
            [this] { CallConfigureDialog<ConfigureTouchscreenAdvanced>(*this); });
    connect(advanced, &ConfigureInputAdvanced::CallMotionTouchConfigDialog, [this] {
        CallConfigureDialog<ConfigureMotionTouch>(*this, input_subsystem);
    });
    connect(advanced, &ConfigureInputAdvanced::CallRingControllerDialog, [this] {
        CallConfigureDialog<ConfigureRingController>(*this, input_subsystem, system.HIDCore());
    });
    connect(advanced, &ConfigureInputAdvanced::CallCameraDialog, [this] {
        CallConfigureDialog<ConfigureCamera>(*this, input_subsystem);
    });

    LoadConfiguration();
}

void ConfigureInput::setConsoleDocked(bool docked) {
    if (console_docked_ == docked) {
        return;
    }
    console_docked_ = docked;
    emit consoleSettingsChanged();
}

void ConfigureInput::setVibrationEnabled(bool enabled) {
    if (vibration_enabled_ == enabled) {
        return;
    }
    vibration_enabled_ = enabled;
    emit consoleSettingsChanged();
}

void ConfigureInput::setMotionEnabled(bool enabled) {
    if (motion_enabled_ == enabled) {
        return;
    }
    motion_enabled_ = enabled;
    emit consoleSettingsChanged();
}

QVariantList ConfigureInput::connectedPlayers() const {
    QVariantList list;
    list.reserve(connected_flags_.size());
    for (const bool connected : connected_flags_) {
        list.push_back(connected);
    }
    return list;
}

void ConfigureInput::SetConnectedFlag(std::size_t player_index, bool checked) {
    if (player_index >= connected_flags_.size()) {
        return;
    }
    const bool changed = connected_flags_[player_index] != checked;
    connected_flags_[player_index] = checked;
    if (changed && player_controllers[player_index] != nullptr
        && player_controllers[player_index]->connected() != checked) {
        player_controllers[player_index]->ConnectPlayer(checked);
    }
}

void ConfigureInput::PropagatePlayerNumberChanged(std::size_t player_index, bool checked,
                                                  bool reconnect_current) {
    if (player_index >= connected_flags_.size()) {
        return;
    }
    SetConnectedFlag(player_index, checked);

    if (checked) {
        if (player_index > 0) {
            PropagatePlayerNumberChanged(player_index - 1, checked);
        }
    } else {
        if (player_index < connected_flags_.size() - 1) {
            PropagatePlayerNumberChanged(player_index + 1, checked);
        }
    }

    if (reconnect_current) {
        SetConnectedFlag(player_index, true);
    }
    emit connectedPlayersChanged();
}

void ConfigureInput::setPlayerConnected(int player_index, bool connected) {
    if (player_index < 0 || static_cast<std::size_t>(player_index) >= connected_flags_.size()) {
        return;
    }
    const bool reconnect_first = !connected && player_index < 7
                                 && connected_flags_[static_cast<std::size_t>(player_index + 1)];
    PropagatePlayerNumberChanged(static_cast<std::size_t>(player_index), connected,
                                 reconnect_first);
}

void ConfigureInput::restoreConsoleDefaults() {
    console_docked_ = true;
    vibration_enabled_ = true;
    motion_enabled_ = true;
    emit consoleSettingsChanged();
}

void ConfigureInput::openVibrationDialog() {
    CallConfigureDialog<ConfigureVibration>(*this, system.HIDCore());
}

void ConfigureInput::openMotionDialog() {
    CallConfigureDialog<ConfigureMotionTouch>(*this, input_subsystem);
}

QList<QWidget*> ConfigureInput::GetSubTabs() const {
    QList<QWidget*> tabs;
    for (auto* player : player_controllers) {
        tabs.push_back(player);
    }
    tabs.push_back(static_cast<QWidget*>(advanced));
    return tabs;
}

void ConfigureInput::ApplyConfiguration() {
    const bool was_global = Settings::values.players.UsingGlobal();
    Settings::values.players.SetGlobal(true);
    for (auto* controller : player_controllers) {
        controller->ApplyConfiguration();
    }

    advanced->ApplyConfiguration();

    const bool pre_docked_mode = Settings::IsDockedMode();
    Settings::values.use_docked_mode.SetValue(console_docked_
                                                 ? Settings::ConsoleMode::Docked
                                                 : Settings::ConsoleMode::Handheld);
    OnDockedModeChanged(pre_docked_mode, console_docked_, system);

    Settings::values.vibration_enabled.SetValue(vibration_enabled_);
    Settings::values.motion_enabled.SetValue(motion_enabled_);
    Settings::values.players.SetGlobal(was_global);
}

void ConfigureInput::LoadConfiguration() {
    const auto* handheld = system.HIDCore().GetEmulatedController(Core::HID::NpadIdType::Handheld);

    LoadPlayerControllerIndices();
    UpdateDockedState(handheld->IsConnected());

    vibration_enabled_ = Settings::values.vibration_enabled.GetValue();
    motion_enabled_ = Settings::values.motion_enabled.GetValue();
    emit consoleSettingsChanged();
}

void ConfigureInput::LoadPlayerControllerIndices() {
    for (std::size_t i = 0; i < connected_flags_.size(); ++i) {
        if (i == 0) {
            auto* handheld =
                system.HIDCore().GetEmulatedController(Core::HID::NpadIdType::Handheld);
            if (handheld->IsConnected()) {
                connected_flags_[i] = true;
                continue;
            }
        }
        const auto* controller = system.HIDCore().GetEmulatedControllerByIndex(i);
        connected_flags_[i] = controller->IsConnected();
    }
    emit connectedPlayersChanged();
}

void ConfigureInput::UpdateDockedState(bool is_handheld) {
    console_mode_locked_ = is_handheld;
    console_docked_ = Settings::IsDockedMode();
    if (is_handheld) {
        console_docked_ = false;
    }
    emit consoleSettingsChanged();
}

void ConfigureInput::UpdateAllInputDevices() {
    for (const auto& player : player_controllers) {
        player->UpdateInputDeviceCombobox();
    }
}

void ConfigureInput::UpdateAllInputProfiles(std::size_t player_index) {
    for (std::size_t i = 0; i < player_controllers.size(); ++i) {
        if (i == player_index) {
            continue;
        }
        player_controllers[i]->UpdateInputProfiles();
    }
}
