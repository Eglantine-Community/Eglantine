// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "yuzu/configuration/configure_input_advanced.h"

#include <algorithm>

#include <QColorDialog>
#include <QUrl>
#include <QVariant>

#include "common/settings.h"
#include "core/core.h"
#include "hid_core/frontend/emulated_controller.h"
#include "hid_core/hid_core.h"
#include "qt_common/qt_compat.h"

ConfigureInputAdvanced::ConfigureInputAdvanced(Core::HID::HIDCore& hid_core_, QWidget* parent)
    : QmlTab(nullptr, parent), hid_core{hid_core_} {
    setAccessibleName(tr("Advanced"));

    LoadConfiguration();

    AddSearchItem(tr("Joy-Con Colors"), tr("Joycon Colors"),
                  tr("Customize left and right Joy-Con body and button colors"));
    const QString devices = tr("Emulated Devices");
    AddSearchItem(tr("Emulated Keyboard"), devices);
    AddSearchItem(tr("Emulated Mouse"), devices);
    AddSearchItem(tr("Touchscreen"), devices);
    AddSearchItem(tr("Debug Controller"), devices);
    AddSearchItem(tr("Ring Controller"), devices);
    AddSearchItem(tr("Infrared Camera"), devices);
    const QString other = tr("Other");
    AddSearchItem(tr("Emulate Analog with Keyboard Input"), other);
    AddSearchItem(tr("Enable UDP controllers"), other);
    AddSearchItem(tr("Controller navigation"), other);
    AddSearchItem(tr("Enable direct JoyCon driver"), other);
    AddSearchItem(tr("Enable direct Pro Controller driver"), other);
    AddSearchItem(tr("Use random Amiibo ID"), other);
    AddSearchItem(tr("Motion / Touch"), other);

    Expose(QStringLiteral("page"), this);
    LoadQml(QUrl(QStringLiteral("qrc:/qml/ConfigureInputAdvanced.qml")));
}

ConfigureInputAdvanced::~ConfigureInputAdvanced() = default;

bool ConfigureInputAdvanced::cameraAvailable() const {
#if defined(YUZU_USE_QT_MULTIMEDIA)
    return true;
#else
    return false;
#endif
}

bool ConfigureInputAdvanced::isWindows() const {
#ifdef _WIN32
    return true;
#else
    return false;
#endif
}

QVariantList ConfigureInputAdvanced::playerColors() const {
    QVariantList players;
    for (const auto& player : controllers_colors) {
        QVariantList colors;
        for (const QColor& color : player) {
            colors.push_back(color.name());
        }
        players.push_back(colors);
    }
    return players;
}

void ConfigureInputAdvanced::chooseColor(int player_index, int button_index) {
    if (player_index < 0 || button_index < 0
        || static_cast<size_t>(player_index) >= controllers_colors.size()
        || static_cast<size_t>(button_index) >= controllers_colors[0].size()) {
        return;
    }
    auto& color = controllers_colors[static_cast<size_t>(player_index)]
                                  [static_cast<size_t>(button_index)];
    const QColor new_color = QColorDialog::getColor(color, this);
    if (!new_color.isValid()) {
        return;
    }
    color = new_color;
    emit playerColorsChanged();
}

void ConfigureInputAdvanced::setOption(const QString& key, bool value) {
    if (options_.contains(key) && options_.value(key).toBool() == value) {
        return;
    }
    options_.insert(key, value);
    emit optionsChanged();
}

void ConfigureInputAdvanced::openDebugControllerDialog() {
    emit CallDebugControllerDialog();
}

void ConfigureInputAdvanced::openTouchscreenConfigDialog() {
    emit CallTouchscreenConfigDialog();
}

void ConfigureInputAdvanced::openMotionTouchConfigDialog() {
    emit CallMotionTouchConfigDialog();
}

void ConfigureInputAdvanced::openRingControllerDialog() {
    emit CallRingControllerDialog();
}

void ConfigureInputAdvanced::openCameraDialog() {
    emit CallCameraDialog();
}

void ConfigureInputAdvanced::ApplyConfiguration() {
    const auto option = [this](const QString& key) {
        return options_.value(key).toBool();
    };

    auto& players = Settings::values.players.GetValue();
    for (size_t player_idx = 0; player_idx < controllers_colors.size(); ++player_idx) {
        const auto& colors = controllers_colors[player_idx];
        auto& player = players[player_idx];

        player.body_color_left = colors[0].rgb();
        player.button_color_left = colors[1].rgb();
        player.body_color_right = colors[2].rgb();
        player.button_color_right = colors[3].rgb();

        hid_core.GetEmulatedControllerByIndex(player_idx)->ReloadColorsFromSettings();
    }

    Settings::values.debug_pad_enabled = option(QStringLiteral("debugEnabled"));
    Settings::values.mouse_enabled = option(QStringLiteral("mouseEnabled"));
    Settings::values.keyboard_enabled = option(QStringLiteral("keyboardEnabled"));
    Settings::values.emulate_analog_keyboard = option(QStringLiteral("emulateAnalogKeyboard"));
    Settings::values.touchscreen.enabled = option(QStringLiteral("touchscreenEnabled"));
    Settings::values.enable_raw_input = option(QStringLiteral("enableRawInput"));
    Settings::values.disable_wgi_xinput = option(QStringLiteral("disableWgiXinput"));
    Settings::values.enable_udp_controller = option(QStringLiteral("enableUdpController"));
    Settings::values.controller_navigation = option(QStringLiteral("controllerNavigation"));
    Settings::values.enable_ring_controller = option(QStringLiteral("enableRingController"));
    Settings::values.enable_ir_sensor = option(QStringLiteral("enableIrSensor"));
    Settings::values.enable_joycon_driver = option(QStringLiteral("enableJoyconDriver"));
    Settings::values.enable_procon_driver = option(QStringLiteral("enableProconDriver"));
    Settings::values.random_amiibo_id = option(QStringLiteral("randomAmiiboId"));
}

void ConfigureInputAdvanced::LoadConfiguration() {
    const auto& players = Settings::values.players.GetValue();
    for (size_t player_idx = 0; player_idx < controllers_colors.size(); ++player_idx) {
        const auto& player = players[player_idx];
        const std::array<u32, 4> colors = {
            player.body_color_left,
            player.button_color_left,
            player.body_color_right,
            player.button_color_right,
        };
        std::transform(colors.begin(), colors.end(), controllers_colors[player_idx].begin(),
                       [](u32 rgb) { return QColor::fromRgb(rgb); });
    }

    options_ = {
        {QStringLiteral("keyboardEnabled"), Settings::values.keyboard_enabled.GetValue()},
        {QStringLiteral("mouseEnabled"), Settings::values.mouse_enabled.GetValue()},
        {QStringLiteral("touchscreenEnabled"), Settings::values.touchscreen.enabled},
        {QStringLiteral("debugEnabled"), Settings::values.debug_pad_enabled.GetValue()},
        {QStringLiteral("enableRingController"),
         Settings::values.enable_ring_controller.GetValue()},
        {QStringLiteral("enableIrSensor"), Settings::values.enable_ir_sensor.GetValue()},
        {QStringLiteral("emulateAnalogKeyboard"),
         Settings::values.emulate_analog_keyboard.GetValue()},
        {QStringLiteral("enableRawInput"), Settings::values.enable_raw_input.GetValue()},
        {QStringLiteral("enableUdpController"), Settings::values.enable_udp_controller.GetValue()},
        {QStringLiteral("controllerNavigation"),
         Settings::values.controller_navigation.GetValue()},
        {QStringLiteral("enableJoyconDriver"), Settings::values.enable_joycon_driver.GetValue()},
        {QStringLiteral("enableProconDriver"), Settings::values.enable_procon_driver.GetValue()},
        {QStringLiteral("randomAmiiboId"), Settings::values.random_amiibo_id.GetValue()},
        {QStringLiteral("disableWgiXinput"), Settings::values.disable_wgi_xinput.GetValue()},
    };

    emit playerColorsChanged();
    emit optionsChanged();
}
