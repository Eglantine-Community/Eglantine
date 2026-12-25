// SPDX-FileCopyrightText: 2022 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <QUrl>

#include "common/settings.h"
#include "core/core.h"
#include "frontend_common/config.h"
#include "hid_core/frontend/emulated_controller.h"
#include "hid_core/hid_core.h"
#include "yuzu/configuration/configure_input_per_game.h"
#include "yuzu/configuration/input_profiles.h"

ConfigureInputPerGame::ConfigureInputPerGame(Core::System& system_, QtConfig* config_,
                                             QWidget* parent)
    : QmlPanel(parent), profiles(std::make_unique<InputProfiles>()), system{system_},
      config{config_} {
    setObjectName(QStringLiteral("ConfigureInputPerGame"));
    setAccessibleName(tr("Input Profiles"));
    Settings::values.players.SetGlobal(false);

    profile_options.append(tr("Use global input configuration"));
    const auto& profile_names = profiles->GetInputProfileNames();
    for (const auto& profile_name : profile_names) {
        profile_options.append(QString::fromStdString(profile_name));
    }
    for (std::size_t player_index = 0; player_index < PlayerCount; ++player_index) {
        const auto& previous_profile =
            Settings::values.players.GetValue()[player_index].profile_name;
        for (std::size_t index = 0; index < profile_names.size(); ++index) {
            if (profile_names[index] == previous_profile) {
                selected[player_index] = static_cast<int>(index + 1);
            }
        }
    }

    LoadConfiguration();

    Expose(QStringLiteral("perGameInput"), this);
    LoadQml(QUrl{QStringLiteral("qrc:/qml/ConfigureInputPerGame.qml")});
}

ConfigureInputPerGame::~ConfigureInputPerGame() = default;

QVariantList ConfigureInputPerGame::selections() const {
    QVariantList list;
    for (const int index : selected) {
        list.append(index);
    }
    return list;
}

void ConfigureInputPerGame::setSelection(int player_index, int option_index) {
    if (player_index < 0 || player_index >= static_cast<int>(PlayerCount) || option_index < 0 ||
        option_index >= profile_options.size()) {
        return;
    }
    auto& current = selected[static_cast<std::size_t>(player_index)];
    if (current == option_index) {
        return;
    }
    current = option_index;
    emit selectionsChanged();
}

void ConfigureInputPerGame::ApplyConfiguration() {
    LoadConfiguration();
    SaveConfiguration();
}

void ConfigureInputPerGame::LoadConfiguration() {
    static constexpr size_t HANDHELD_INDEX = 8;

    auto& hid_core = system.HIDCore();
    for (size_t player_index = 0; player_index < PlayerCount; ++player_index) {
        Settings::values.players.SetGlobal(false);

        auto* emulated_controller = hid_core.GetEmulatedControllerByIndex(player_index);
        const auto selection_index = selected[player_index];
        if (selection_index == 0) {
            Settings::values.players.GetValue()[player_index].profile_name = "";
            if (player_index == 0) {
                Settings::values.players.GetValue()[HANDHELD_INDEX] = {};
            }
            Settings::values.players.SetGlobal(true);
            emulated_controller->ReloadFromSettings();
            continue;
        }
        const auto profile_name = profile_options.value(selection_index).toStdString();
        if (profile_name.empty()) {
            continue;
        }
        auto& player = Settings::values.players.GetValue()[player_index];
        player.profile_name = profile_name;
        profiles->LoadProfile(profile_name, player_index);
        player.connected = true;

        emulated_controller->ReloadFromSettings();

        if (player_index > 0) {
            continue;
        }
        auto& handheld_player = Settings::values.players.GetValue()[HANDHELD_INDEX];
        auto* handheld_controller = hid_core.GetEmulatedController(Core::HID::NpadIdType::Handheld);
        if (player.controller_type == Settings::ControllerType::Handheld) {
            handheld_player = player;
        } else {
            handheld_player = {};
        }
        handheld_controller->ReloadFromSettings();
    }
}

void ConfigureInputPerGame::SaveConfiguration() {
    Settings::values.players.SetGlobal(false);

    config->ClearControlPlayerValues();
    for (size_t index = 0; index < Settings::values.players.GetValue().size(); ++index) {
        config->SaveQtControlPlayerValues(index);
    }
}
