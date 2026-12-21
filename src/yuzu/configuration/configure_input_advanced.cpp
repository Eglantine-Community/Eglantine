// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <QCheckBox>
#include <QColorDialog>
#include <QComboBox>
#include <QHBoxLayout>
#include <QLabel>
#include <QPushButton>
#include <QSignalBlocker>
#include <QSlider>
#include <QSpinBox>
#include "common/joycon2_mouse.h"
#include "common/settings.h"
#include "core/core.h"
#include "hid_core/frontend/emulated_controller.h"
#include "hid_core/hid_core.h"
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
#include "input_common/drivers/switch2_native.h"
#endif
#include "qt_common/qt_compat.h"
#include "ui_configure_input_advanced.h"
#include "yuzu/configuration/configure_input_advanced.h"

ConfigureInputAdvanced::ConfigureInputAdvanced(Core::HID::HIDCore& hid_core_, QWidget* parent)
    : QWidget(parent), ui(std::make_unique<Ui::ConfigureInputAdvanced>()), hid_core{hid_core_} {
    ui->setupUi(this);

    controllers_color_buttons = {{
        {
            ui->player1_left_body_button,
            ui->player1_left_buttons_button,
            ui->player1_right_body_button,
            ui->player1_right_buttons_button,
        },
        {
            ui->player2_left_body_button,
            ui->player2_left_buttons_button,
            ui->player2_right_body_button,
            ui->player2_right_buttons_button,
        },
        {
            ui->player3_left_body_button,
            ui->player3_left_buttons_button,
            ui->player3_right_body_button,
            ui->player3_right_buttons_button,
        },
        {
            ui->player4_left_body_button,
            ui->player4_left_buttons_button,
            ui->player4_right_body_button,
            ui->player4_right_buttons_button,
        },
        {
            ui->player5_left_body_button,
            ui->player5_left_buttons_button,
            ui->player5_right_body_button,
            ui->player5_right_buttons_button,
        },
        {
            ui->player6_left_body_button,
            ui->player6_left_buttons_button,
            ui->player6_right_body_button,
            ui->player6_right_buttons_button,
        },
        {
            ui->player7_left_body_button,
            ui->player7_left_buttons_button,
            ui->player7_right_body_button,
            ui->player7_right_buttons_button,
        },
        {
            ui->player8_left_body_button,
            ui->player8_left_buttons_button,
            ui->player8_right_body_button,
            ui->player8_right_buttons_button,
        },
    }};

    for (std::size_t player_idx = 0; player_idx < controllers_color_buttons.size(); ++player_idx) {
        auto& color_buttons = controllers_color_buttons[player_idx];
        for (std::size_t button_idx = 0; button_idx < color_buttons.size(); ++button_idx) {
            connect(color_buttons[button_idx], &QPushButton::clicked, this,
                    [this, player_idx, button_idx] {
                        OnControllerButtonClick(player_idx, button_idx);
                    });
        }
    }

    connect(ui->mouse_enabled, &QCheckBox::STATE_CHANGED, this,
            &ConfigureInputAdvanced::UpdateUIEnabled);
    connect(ui->debug_enabled, &QCheckBox::STATE_CHANGED, this,
            &ConfigureInputAdvanced::UpdateUIEnabled);
    connect(ui->touchscreen_enabled, &QCheckBox::STATE_CHANGED, this,
            &ConfigureInputAdvanced::UpdateUIEnabled);
    connect(ui->enable_ring_controller, &QCheckBox::STATE_CHANGED, this,
            &ConfigureInputAdvanced::UpdateUIEnabled);

    connect(ui->debug_configure, &QPushButton::clicked, this,
            [this] { CallDebugControllerDialog(); });
    connect(ui->touchscreen_advanced, &QPushButton::clicked, this,
            [this] { CallTouchscreenConfigDialog(); });
    connect(ui->buttonMotionTouch, &QPushButton::clicked, this,
            [this] { CallMotionTouchConfigDialog(); });
    connect(ui->ring_controller_configure, &QPushButton::clicked, this,
            [this] { CallRingControllerDialog(); });
    connect(ui->camera_configure, &QPushButton::clicked, this, [this] { CallCameraDialog(); });

#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    auto* sw2_scan_label = new QLabel(tr("Switch 2 BLE Scanner Mode"), ui->otherGroupBox);
    sw2_scan_mode_combo = new QComboBox(ui->otherGroupBox);
    sw2_scan_mode_combo->addItems({tr("Auto-Stop After Connect (Recommended)"),
                                   tr("Always Scan (Hot-Join)")});
    const QString scan_tip = tr(
        "Auto-Stop After Connect stops BLE scanning once controllers connect so 100% of radio "
        "airtime goes to HD Rumble 2 and optical mouse tracking.");
    sw2_scan_label->setToolTip(scan_tip);
    sw2_scan_mode_combo->setToolTip(scan_tip);
    connect(sw2_scan_mode_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            [](int idx) {
                Settings::values.sw2_ble_scan_mode.SetValue(std::clamp(idx, 0, 1));
                InputCommon::ApplySwitch2LiveSettings();
            });
    ui->OtherGridLayout->addWidget(sw2_scan_label, 10, 0);
    ui->OtherGridLayout->addWidget(sw2_scan_mode_combo, 10, 1, 1, 2);

    auto* sw2_scan_note = new QLabel(
        tr("Auto-Stop After Connect provides the smoothest HD Rumble 2 and optical mouse tracking."),
        ui->otherGroupBox);
    sw2_scan_note->setWordWrap(true);
    ui->OtherGridLayout->addWidget(sw2_scan_note, 11, 0, 1, 3);

    auto add_sw2_slider = [&](int grid_row, const QString& label_text, const QString& tip,
                              int min_v, int max_v, QSlider*& slider, QSpinBox*& spin,
                              auto setter) {
        auto* lbl = new QLabel(label_text, ui->otherGroupBox);
        lbl->setToolTip(tip);
        auto* row_host = new QWidget(ui->otherGroupBox);
        auto* row_lay = new QHBoxLayout(row_host);
        row_lay->setContentsMargins(0, 0, 0, 0);
        row_lay->setSpacing(6);
        slider = new QSlider(Qt::Horizontal, row_host);
        slider->setRange(min_v, max_v);
        slider->setToolTip(tip);
        spin = new QSpinBox(row_host);
        spin->setRange(min_v, max_v);
        spin->setSuffix(QStringLiteral("%"));
        spin->setToolTip(tip);
        connect(slider, &QSlider::valueChanged, spin, &QSpinBox::setValue);
        connect(spin, qOverload<int>(&QSpinBox::valueChanged), slider, &QSlider::setValue);
        connect(spin, qOverload<int>(&QSpinBox::valueChanged), this,
                [setter, min_v, max_v](int v) {
                    setter(std::clamp(v, min_v, max_v));
                    InputCommon::ApplySwitch2LiveSettings();
                });
        row_lay->addWidget(slider, 1);
        row_lay->addWidget(spin);
        ui->OtherGridLayout->addWidget(lbl, grid_row, 0);
        ui->OtherGridLayout->addWidget(row_host, grid_row, 1, 1, 2);
    };

    add_sw2_slider(
        12, tr("HD Rumble 2 Weak Boost"),
        tr("Smoothly lifts subtle low-amplitude textures (0.001..0.35) only after the 0.001 "
           "silence gate. Never raises idle silence or exceeds the Joy-Con 2 450/1023 ceiling."),
        0, 100, sw2_weak_boost_slider, sw2_weak_boost_spin,
        [](int v) { Settings::values.switch2_rumble_weak_boost.SetValue(v); });
    add_sw2_slider(
        13, tr("Joy-Con 2 HD Rumble 2 Strength"),
        tr("Scales Joy-Con 2 HD Rumble 2 strength (0%-150%). Above 100% uses a smooth "
           "soft-limiter into the hard 450/1023 combined LF+HF ceiling to prevent rattle."),
        0, 150, sw2_jc2_strength_slider, sw2_jc2_strength_spin,
        [](int v) { Settings::values.switch2_jc2_rumble_strength.SetValue(v); });
    add_sw2_slider(
        14, tr("Pro 2 HD Rumble 2 Strength"),
        tr("Scales Pro Controller 2 HD Rumble 2 strength (0%-150%) independently of Joy-Con 2."),
        0, 150, sw2_pro2_strength_slider, sw2_pro2_strength_spin,
        [](int v) { Settings::values.switch2_pro2_rumble_strength.SetValue(v); });

    sw2_pc_click_map_check =
        new QCheckBox(tr("Map PC Mouse Clicks to R/ZR (or L/ZL)"), ui->otherGroupBox);
    sw2_pc_click_map_check->setToolTip(
        tr("Maps Left/Right PC mouse clicks to Joy-Con 2 shoulder buttons (R/ZR, or L/ZL when "
           "Force Left is active) while PC mouse emulation is active in the focused game window."));
    connect(sw2_pc_click_map_check, &QCheckBox::toggled, this, [](bool checked) {
        Settings::values.switch2_pc_mouse_click_map.SetValue(checked);
        Common::Input::JoyCon2MouseHub::Instance().SetPcClickMappingEnabled(checked);
        InputCommon::ApplySwitch2LiveSettings();
    });
    ui->OtherGridLayout->addWidget(sw2_pc_click_map_check, 15, 0, 1, 3);

    auto* sw2_label = new QLabel(tr("Switch 2 Advanced Tuning && Power"), ui->otherGroupBox);
    auto* sw2_btn = new QPushButton(tr("Configure"), ui->otherGroupBox);
    connect(sw2_btn, &QPushButton::clicked, this, [this] { CallSwitch2ConfigDialog(); });
    ui->OtherGridLayout->addWidget(sw2_label, 16, 0);
    ui->OtherGridLayout->addWidget(sw2_btn, 16, 2);
#endif

#ifndef _WIN32
    ui->enable_raw_input->setVisible(false);
    ui->disable_wgi_xinput->setVisible(false);
#endif

    LoadConfiguration();
}

ConfigureInputAdvanced::~ConfigureInputAdvanced() = default;

void ConfigureInputAdvanced::OnControllerButtonClick(std::size_t player_idx,
                                                     std::size_t button_idx) {
    const QColor new_bg_color = QColorDialog::getColor(controllers_colors[player_idx][button_idx]);
    if (!new_bg_color.isValid()) {
        return;
    }
    controllers_colors[player_idx][button_idx] = new_bg_color;
    controllers_color_buttons[player_idx][button_idx]->setStyleSheet(
        QStringLiteral("background-color: %1; min-width: 60px;")
            .arg(controllers_colors[player_idx][button_idx].name()));
}

void ConfigureInputAdvanced::ApplyConfiguration() {
    for (std::size_t player_idx = 0; player_idx < controllers_color_buttons.size(); ++player_idx) {
        auto& player = Settings::values.players.GetValue()[player_idx];
        std::array<u32, 4> colors{};
        std::transform(controllers_colors[player_idx].begin(), controllers_colors[player_idx].end(),
                       colors.begin(), [](QColor color) { return color.rgb(); });

        player.body_color_left = colors[0];
        player.button_color_left = colors[1];
        player.body_color_right = colors[2];
        player.button_color_right = colors[3];

        hid_core.GetEmulatedControllerByIndex(player_idx)->ReloadColorsFromSettings();
    }

    Settings::values.debug_pad_enabled = ui->debug_enabled->isChecked();
    Settings::values.mouse_enabled = ui->mouse_enabled->isChecked();
    Settings::values.keyboard_enabled = ui->keyboard_enabled->isChecked();
    Settings::values.emulate_analog_keyboard = ui->emulate_analog_keyboard->isChecked();
    Settings::values.touchscreen.enabled = ui->touchscreen_enabled->isChecked();
    Settings::values.enable_raw_input = ui->enable_raw_input->isChecked();
    Settings::values.disable_wgi_xinput = ui->disable_wgi_xinput->isChecked();
    Settings::values.enable_udp_controller = ui->enable_udp_controller->isChecked();
    Settings::values.controller_navigation = ui->controller_navigation->isChecked();
    Settings::values.enable_ring_controller = ui->enable_ring_controller->isChecked();
    Settings::values.enable_ir_sensor = ui->enable_ir_sensor->isChecked();
    Settings::values.enable_joycon_driver = ui->enable_joycon_driver->isChecked();
    Settings::values.enable_procon_driver = ui->enable_procon_driver->isChecked();
    Settings::values.random_amiibo_id = ui->random_amiibo_id->isChecked();
    if (sw2_scan_mode_combo != nullptr) {
        Settings::values.sw2_ble_scan_mode.SetValue(
            std::clamp(sw2_scan_mode_combo->currentIndex(), 0, 1));
    }
    if (sw2_weak_boost_spin != nullptr) {
        Settings::values.switch2_rumble_weak_boost.SetValue(
            std::clamp(sw2_weak_boost_spin->value(), 0, 100));
    }
    if (sw2_jc2_strength_spin != nullptr) {
        Settings::values.switch2_jc2_rumble_strength.SetValue(
            std::clamp(sw2_jc2_strength_spin->value(), 0, 150));
    }
    if (sw2_pro2_strength_spin != nullptr) {
        Settings::values.switch2_pro2_rumble_strength.SetValue(
            std::clamp(sw2_pro2_strength_spin->value(), 0, 150));
    }
    if (sw2_pc_click_map_check != nullptr) {
        const bool checked = sw2_pc_click_map_check->isChecked();
        Settings::values.switch2_pc_mouse_click_map.SetValue(checked);
        Common::Input::JoyCon2MouseHub::Instance().SetPcClickMappingEnabled(checked);
    }
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    InputCommon::ApplySwitch2LiveSettings();
#endif
}

void ConfigureInputAdvanced::ReloadSwitch2Controls() {
    if (sw2_scan_mode_combo != nullptr) {
        QSignalBlocker sb(sw2_scan_mode_combo);
        sw2_scan_mode_combo->setCurrentIndex(
            std::clamp(Settings::values.sw2_ble_scan_mode.GetValue(), 0, 1));
    }
    if (sw2_weak_boost_spin != nullptr && sw2_weak_boost_slider != nullptr) {
        QSignalBlocker sb1(sw2_weak_boost_spin);
        QSignalBlocker sb2(sw2_weak_boost_slider);
        const int v = std::clamp(Settings::values.switch2_rumble_weak_boost.GetValue(), 0, 100);
        sw2_weak_boost_spin->setValue(v);
        sw2_weak_boost_slider->setValue(v);
    }
    if (sw2_jc2_strength_spin != nullptr && sw2_jc2_strength_slider != nullptr) {
        QSignalBlocker sb1(sw2_jc2_strength_spin);
        QSignalBlocker sb2(sw2_jc2_strength_slider);
        const int v = std::clamp(Settings::values.switch2_jc2_rumble_strength.GetValue(), 0, 150);
        sw2_jc2_strength_spin->setValue(v);
        sw2_jc2_strength_slider->setValue(v);
    }
    if (sw2_pro2_strength_spin != nullptr && sw2_pro2_strength_slider != nullptr) {
        QSignalBlocker sb1(sw2_pro2_strength_spin);
        QSignalBlocker sb2(sw2_pro2_strength_slider);
        const int v = std::clamp(Settings::values.switch2_pro2_rumble_strength.GetValue(), 0, 150);
        sw2_pro2_strength_spin->setValue(v);
        sw2_pro2_strength_slider->setValue(v);
    }
    if (sw2_pc_click_map_check != nullptr) {
        QSignalBlocker sb(sw2_pc_click_map_check);
        sw2_pc_click_map_check->setChecked(Settings::values.switch2_pc_mouse_click_map.GetValue());
    }
}

void ConfigureInputAdvanced::LoadConfiguration() {
    for (std::size_t player_idx = 0; player_idx < controllers_color_buttons.size(); ++player_idx) {
        auto& player = Settings::values.players.GetValue()[player_idx];
        std::array<u32, 4> colors = {
            player.body_color_left,
            player.button_color_left,
            player.body_color_right,
            player.button_color_right,
        };

        std::transform(colors.begin(), colors.end(), controllers_colors[player_idx].begin(),
                       [](u32 rgb) { return QColor::fromRgb(rgb); });

        for (std::size_t button_idx = 0; button_idx < colors.size(); ++button_idx) {
            controllers_color_buttons[player_idx][button_idx]->setStyleSheet(
                QStringLiteral("background-color: %1; min-width: 60px;")
                    .arg(controllers_colors[player_idx][button_idx].name()));
        }
    }

    ui->debug_enabled->setChecked(Settings::values.debug_pad_enabled.GetValue());
    ui->mouse_enabled->setChecked(Settings::values.mouse_enabled.GetValue());
    ui->keyboard_enabled->setChecked(Settings::values.keyboard_enabled.GetValue());
    ui->emulate_analog_keyboard->setChecked(Settings::values.emulate_analog_keyboard.GetValue());
    ui->touchscreen_enabled->setChecked(Settings::values.touchscreen.enabled);
    ui->enable_raw_input->setChecked(Settings::values.enable_raw_input.GetValue());
    ui->disable_wgi_xinput->setChecked(Settings::values.disable_wgi_xinput.GetValue());
    ui->enable_udp_controller->setChecked(Settings::values.enable_udp_controller.GetValue());
    ui->controller_navigation->setChecked(Settings::values.controller_navigation.GetValue());
    ui->enable_ring_controller->setChecked(Settings::values.enable_ring_controller.GetValue());
    ui->enable_ir_sensor->setChecked(Settings::values.enable_ir_sensor.GetValue());
    ui->enable_joycon_driver->setChecked(Settings::values.enable_joycon_driver.GetValue());
    ui->enable_procon_driver->setChecked(Settings::values.enable_procon_driver.GetValue());
    ui->random_amiibo_id->setChecked(Settings::values.random_amiibo_id.GetValue());
    ReloadSwitch2Controls();

    UpdateUIEnabled();
}

void ConfigureInputAdvanced::changeEvent(QEvent* event) {
    if (event->type() == QEvent::LanguageChange) {
        RetranslateUI();
    }

    QWidget::changeEvent(event);
}

void ConfigureInputAdvanced::RetranslateUI() {
    ui->retranslateUi(this);
}

void ConfigureInputAdvanced::UpdateUIEnabled() {
    ui->debug_configure->setEnabled(ui->debug_enabled->isChecked());
    ui->touchscreen_advanced->setEnabled(ui->touchscreen_enabled->isChecked());
    ui->ring_controller_configure->setEnabled(ui->enable_ring_controller->isChecked());
#if !defined(YUZU_USE_QT_MULTIMEDIA)
    ui->enable_ir_sensor->setEnabled(false);
    ui->camera_configure->setEnabled(false);
#endif
}
