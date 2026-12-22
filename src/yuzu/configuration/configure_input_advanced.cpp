// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <QCheckBox>
#include <QColorDialog>
#include <QComboBox>
#include <QFrame>
#include <QHBoxLayout>
#include <QKeySequenceEdit>
#include <QLabel>
#include <QPushButton>
#include <QScrollArea>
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
    sw2_scan_mode_combo->addItems({tr("Auto-Stop After Full Pair / Controllers Connect"),
                                   tr("Always Scan (Hot-Join)"),
                                   tr("Manual Scan (Start / Stop Button)")});
    const QString scan_tip = tr(
        "Auto-Stop keeps scanning until both halves of a Joy-Con 2 pair connect (or all saved "
        "controllers reconnect). Manual Scan only scans between Start Scanning and Stop Scanning.");
    sw2_scan_label->setToolTip(scan_tip);
    sw2_scan_mode_combo->setToolTip(scan_tip);
    connect(sw2_scan_mode_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            [](int idx) {
                Settings::values.sw2_ble_scan_mode.SetValue(std::clamp(idx, 0, 2));
                InputCommon::ApplySwitch2LiveSettings();
            });
    ui->OtherGridLayout->addWidget(sw2_scan_label, 10, 0);
    ui->OtherGridLayout->addWidget(sw2_scan_mode_combo, 10, 1, 1, 2);

    auto* pc_cursor_lbl = new QLabel(tr("PC Mouse Cursor Mode"), ui->otherGroupBox);
    sw2_pc_cursor_mode_combo = new QComboBox(ui->otherGroupBox);
    sw2_pc_cursor_mode_combo->addItems(
        {tr("Align Windows & Switch 2 Cursor (Windowed Sync)"),
         tr("Lock & Hide Windows Cursor (Raw Relative)")});
    connect(sw2_pc_cursor_mode_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            [](int idx) {
                const int clamped = std::clamp(idx, 0, 1);
                Settings::values.switch2_pc_mouse_cursor_mode.SetValue(clamped);
                Common::Input::JoyCon2MouseHub::Instance().SetPcCursorMode(
                    static_cast<Common::Input::PcMouseCursorMode>(clamped));
                InputCommon::ApplySwitch2LiveSettings();
            });
    ui->OtherGridLayout->addWidget(pc_cursor_lbl, 11, 0);
    ui->OtherGridLayout->addWidget(sw2_pc_cursor_mode_combo, 11, 1, 1, 2);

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
    ui->OtherGridLayout->addWidget(sw2_pc_click_map_check, 12, 0, 1, 3);

    sw2_pc_wasd_check =
        new QCheckBox(tr("Pass WASD to Left Control Stick (PC Mouse Mode)"), ui->otherGroupBox);
    sw2_pc_wasd_check->setToolTip(
        tr("Opt-in: feeds configured movement keys as normalized Left Stick input while PC Mouse "
           "Emulation is active and the game window is focused."));
    ui->OtherGridLayout->addWidget(sw2_pc_wasd_check, 13, 0, 1, 3);

    auto* wasd_host = new QWidget(ui->otherGroupBox);
    auto* wasd_row = new QHBoxLayout(wasd_host);
    wasd_row->setContentsMargins(0, 0, 0, 0);
    wasd_row->setSpacing(4);
    auto make_key_edit = [&](const QString& lbl_text, QKeySequenceEdit*& edit, auto setter) {
        wasd_row->addWidget(new QLabel(lbl_text, wasd_host));
        edit = new QKeySequenceEdit(wasd_host);
        edit->setMaximumSequenceLength(1);
        edit->setFixedWidth(48);
        connect(edit, &QKeySequenceEdit::keySequenceChanged, this,
                [setter](const QKeySequence& seq) {
                    if (seq.count() > 0) {
                        setter(seq[0].key());
                    }
                });
        wasd_row->addWidget(edit);
    };
    make_key_edit(tr("Up:"), sw2_wasd_up_edit,
                  [](int k) { Settings::values.switch2_pc_wasd_up.SetValue(k); });
    make_key_edit(tr("Down:"), sw2_wasd_down_edit,
                  [](int k) { Settings::values.switch2_pc_wasd_down.SetValue(k); });
    make_key_edit(tr("Left:"), sw2_wasd_left_edit,
                  [](int k) { Settings::values.switch2_pc_wasd_left.SetValue(k); });
    make_key_edit(tr("Right:"), sw2_wasd_right_edit,
                  [](int k) { Settings::values.switch2_pc_wasd_right.SetValue(k); });
    wasd_row->addStretch(1);
    ui->OtherGridLayout->addWidget(new QLabel(tr("WASD Stick Keys"), ui->otherGroupBox), 14, 0);
    ui->OtherGridLayout->addWidget(wasd_host, 14, 1, 1, 2);

    connect(sw2_pc_wasd_check, &QCheckBox::toggled, this, [this](bool checked) {
        Settings::values.switch2_pc_wasd_stick.SetValue(checked);
        Common::Input::JoyCon2MouseHub::Instance().SetPcWasdEnabled(checked);
        if (sw2_wasd_up_edit != nullptr) {
            sw2_wasd_up_edit->setEnabled(checked);
            sw2_wasd_down_edit->setEnabled(checked);
            sw2_wasd_left_edit->setEnabled(checked);
            sw2_wasd_right_edit->setEnabled(checked);
        }
        InputCommon::ApplySwitch2LiveSettings();
    });

    auto* pc_hotkey_note = new QLabel(
        tr("PC Mouse Capture Toggle Hotkey: F9 (Esc unlocks cursor; customize in Hotkeys)"),
        ui->otherGroupBox);
    pc_hotkey_note->setWordWrap(true);
    ui->OtherGridLayout->addWidget(pc_hotkey_note, 15, 0, 1, 3);

    auto add_sw2_slider = [&](int grid_row, const QString& label_text, const QString& tip,
                              int min_v, int max_v, const QString& suffix, QSlider*& slider,
                              QSpinBox*& spin, auto setter) {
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
        if (!suffix.isEmpty()) {
            spin->setSuffix(suffix);
        }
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
        16, tr("Mouse Mode Sensitivity"),
        tr("Adjusts Joy-Con 2 optical mouse and PC mouse mode speed (1%-1000%, default 100%)."),
        1, 1000, QStringLiteral("%"), sw2_mouse_sens_slider, sw2_mouse_sens_spin, [](int v) {
            Settings::values.sw2_mouse_sensitivity.SetValue(v);
            Common::Input::JoyCon2MouseHub::Instance().SetSensitivityPercent(v);
        });

    add_sw2_slider(
        17, tr("Optical Lift-Off Threshold"),
        tr("Surface distance threshold for entering/exiting physical Joy-Con 2 mouse mode."),
        100, 2500, {}, sw2_liftoff_slider, sw2_liftoff_spin,
        [](int v) { Settings::values.sw2_mouse_liftoff_threshold.SetValue(v); });

    sw2_smoothing_1000hz_check =
        new QCheckBox(tr("1000 Hz Optical Mouse Smoothing"), ui->otherGroupBox);
    connect(sw2_smoothing_1000hz_check, &QCheckBox::toggled, this, [](bool checked) {
        Settings::values.sw2_mouse_smoothing_1000hz.SetValue(checked);
        InputCommon::ApplySwitch2LiveSettings();
    });
    ui->OtherGridLayout->addWidget(sw2_smoothing_1000hz_check, 18, 0, 1, 3);

    sw2_stabilizer_combo = new QComboBox(ui->otherGroupBox);
    sw2_stabilizer_combo->addItems({tr("Raw"), tr("Stable"), tr("VStable")});
    connect(sw2_stabilizer_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            [](int idx) {
                Settings::values.sw2_mouse_stabilizer.SetValue(std::clamp(idx, 0, 2));
                InputCommon::ApplySwitch2LiveSettings();
            });
    ui->OtherGridLayout->addWidget(new QLabel(tr("Optical Stabilizer"), ui->otherGroupBox), 19, 0);
    ui->OtherGridLayout->addWidget(sw2_stabilizer_combo, 19, 1, 1, 2);

    sw2_gyro_mode_combo = new QComboBox(ui->otherGroupBox);
    sw2_gyro_mode_combo->addItems({tr("6-Axis Only"), tr("9-Axis Assist (Magnetometer)")});
    connect(sw2_gyro_mode_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            [](int idx) {
                Settings::values.sw2_gyro_mode.SetValue(std::clamp(idx, 0, 1));
                InputCommon::ApplySwitch2LiveSettings();
            });
    ui->OtherGridLayout->addWidget(new QLabel(tr("Switch 2 Gyro Mode"), ui->otherGroupBox), 20, 0);
    ui->OtherGridLayout->addWidget(sw2_gyro_mode_combo, 20, 1, 1, 2);

    auto* gyro_flags_host = new QWidget(ui->otherGroupBox);
    auto* gyro_flags_row = new QHBoxLayout(gyro_flags_host);
    gyro_flags_row->setContentsMargins(0, 0, 0, 0);
    gyro_flags_row->setSpacing(10);
    sw2_horizon_lock_check = new QCheckBox(tr("Horizon Lock"), gyro_flags_host);
    sw2_djg_check = new QCheckBox(tr("Dual Joy-Con Gyro (DJG)"), gyro_flags_host);
    connect(sw2_horizon_lock_check, &QCheckBox::toggled, this, [](bool checked) {
        Settings::values.sw2_gyro_horizon_lock.SetValue(checked);
        InputCommon::ApplySwitch2LiveSettings();
    });
    connect(sw2_djg_check, &QCheckBox::toggled, this, [](bool checked) {
        Settings::values.sw2_djg_enabled.SetValue(checked);
        InputCommon::ApplySwitch2LiveSettings();
    });
    gyro_flags_row->addWidget(sw2_horizon_lock_check);
    gyro_flags_row->addWidget(sw2_djg_check);
    gyro_flags_row->addStretch(1);
    ui->OtherGridLayout->addWidget(gyro_flags_host, 21, 0, 1, 3);

    add_sw2_slider(
        22, tr("HD Rumble 2 Weak Boost"),
        tr("Smoothly lifts subtle low-amplitude textures (0.001..0.35) only after the 0.001 "
           "silence gate. Never raises idle silence or exceeds the Joy-Con 2 450/1023 ceiling."),
        0, 100, QStringLiteral("%"), sw2_weak_boost_slider, sw2_weak_boost_spin,
        [](int v) { Settings::values.switch2_rumble_weak_boost.SetValue(v); });
    add_sw2_slider(
        23, tr("Joy-Con 2 HD Rumble 2 Strength"),
        tr("Scales Joy-Con 2 HD Rumble 2 strength (0%-150%). Above 100% uses a smooth "
           "soft-limiter into the hard 450/1023 combined LF+HF ceiling to prevent rattle."),
        0, 150, QStringLiteral("%"), sw2_jc2_strength_slider, sw2_jc2_strength_spin,
        [](int v) { Settings::values.switch2_jc2_rumble_strength.SetValue(v); });
    add_sw2_slider(
        24, tr("Pro 2 HD Rumble 2 Strength"),
        tr("Scales Pro Controller 2 HD Rumble 2 strength (0%-150%) independently of Joy-Con 2."),
        0, 150, QStringLiteral("%"), sw2_pro2_strength_slider, sw2_pro2_strength_spin,
        [](int v) { Settings::values.switch2_pro2_rumble_strength.SetValue(v); });

    auto* sw2_label = new QLabel(tr("Switch 2 Advanced Tuning && Calibration"), ui->otherGroupBox);
    auto* sw2_btn = new QPushButton(tr("Configure"), ui->otherGroupBox);
    connect(sw2_btn, &QPushButton::clicked, this, [this] { CallSwitch2ConfigDialog(); });
    ui->OtherGridLayout->addWidget(sw2_label, 25, 0);
    ui->OtherGridLayout->addWidget(sw2_btn, 25, 2);

    auto* right_scroll = new QScrollArea(ui->mainInputAdvanced);
    right_scroll->setFrameShape(QFrame::NoFrame);
    right_scroll->setWidgetResizable(true);
    ui->main->removeWidget(ui->rightInputAdvanced);
    right_scroll->setWidget(ui->rightInputAdvanced);
    ui->main->addWidget(right_scroll, 1);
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
            std::clamp(sw2_scan_mode_combo->currentIndex(), 0, 2));
    }
    if (sw2_pc_cursor_mode_combo != nullptr) {
        const int mode = std::clamp(sw2_pc_cursor_mode_combo->currentIndex(), 0, 1);
        Settings::values.switch2_pc_mouse_cursor_mode.SetValue(mode);
        Common::Input::JoyCon2MouseHub::Instance().SetPcCursorMode(
            static_cast<Common::Input::PcMouseCursorMode>(mode));
    }
    if (sw2_pc_click_map_check != nullptr) {
        const bool checked = sw2_pc_click_map_check->isChecked();
        Settings::values.switch2_pc_mouse_click_map.SetValue(checked);
        Common::Input::JoyCon2MouseHub::Instance().SetPcClickMappingEnabled(checked);
    }
    if (sw2_pc_wasd_check != nullptr) {
        const bool checked = sw2_pc_wasd_check->isChecked();
        Settings::values.switch2_pc_wasd_stick.SetValue(checked);
        Common::Input::JoyCon2MouseHub::Instance().SetPcWasdEnabled(checked);
    }
    if (sw2_wasd_up_edit != nullptr && sw2_wasd_up_edit->keySequence().count() > 0) {
        Settings::values.switch2_pc_wasd_up.SetValue(sw2_wasd_up_edit->keySequence()[0].key());
    }
    if (sw2_wasd_down_edit != nullptr && sw2_wasd_down_edit->keySequence().count() > 0) {
        Settings::values.switch2_pc_wasd_down.SetValue(sw2_wasd_down_edit->keySequence()[0].key());
    }
    if (sw2_wasd_left_edit != nullptr && sw2_wasd_left_edit->keySequence().count() > 0) {
        Settings::values.switch2_pc_wasd_left.SetValue(sw2_wasd_left_edit->keySequence()[0].key());
    }
    if (sw2_wasd_right_edit != nullptr && sw2_wasd_right_edit->keySequence().count() > 0) {
        Settings::values.switch2_pc_wasd_right.SetValue(
            sw2_wasd_right_edit->keySequence()[0].key());
    }
    if (sw2_mouse_sens_spin != nullptr) {
        const int sens = std::clamp(sw2_mouse_sens_spin->value(), 1, 1000);
        Settings::values.sw2_mouse_sensitivity.SetValue(sens);
        Common::Input::JoyCon2MouseHub::Instance().SetSensitivityPercent(sens);
    }
    if (sw2_liftoff_spin != nullptr) {
        Settings::values.sw2_mouse_liftoff_threshold.SetValue(
            std::clamp(sw2_liftoff_spin->value(), 100, 2500));
    }
    if (sw2_smoothing_1000hz_check != nullptr) {
        Settings::values.sw2_mouse_smoothing_1000hz.SetValue(
            sw2_smoothing_1000hz_check->isChecked());
    }
    if (sw2_stabilizer_combo != nullptr) {
        Settings::values.sw2_mouse_stabilizer.SetValue(
            std::clamp(sw2_stabilizer_combo->currentIndex(), 0, 2));
    }
    if (sw2_gyro_mode_combo != nullptr) {
        Settings::values.sw2_gyro_mode.SetValue(
            std::clamp(sw2_gyro_mode_combo->currentIndex(), 0, 1));
    }
    if (sw2_horizon_lock_check != nullptr) {
        Settings::values.sw2_gyro_horizon_lock.SetValue(sw2_horizon_lock_check->isChecked());
    }
    if (sw2_djg_check != nullptr) {
        Settings::values.sw2_djg_enabled.SetValue(sw2_djg_check->isChecked());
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
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    InputCommon::ApplySwitch2LiveSettings();
#endif
}

void ConfigureInputAdvanced::ReloadSwitch2Controls() {
    if (sw2_scan_mode_combo != nullptr) {
        QSignalBlocker sb(sw2_scan_mode_combo);
        sw2_scan_mode_combo->setCurrentIndex(
            std::clamp(Settings::values.sw2_ble_scan_mode.GetValue(), 0, 2));
    }
    if (sw2_pc_cursor_mode_combo != nullptr) {
        QSignalBlocker sb(sw2_pc_cursor_mode_combo);
        sw2_pc_cursor_mode_combo->setCurrentIndex(
            std::clamp(Settings::values.switch2_pc_mouse_cursor_mode.GetValue(), 0, 1));
    }
    if (sw2_pc_click_map_check != nullptr) {
        QSignalBlocker sb(sw2_pc_click_map_check);
        sw2_pc_click_map_check->setChecked(Settings::values.switch2_pc_mouse_click_map.GetValue());
    }
    if (sw2_pc_wasd_check != nullptr) {
        QSignalBlocker sb(sw2_pc_wasd_check);
        const bool wasd_on = Settings::values.switch2_pc_wasd_stick.GetValue();
        sw2_pc_wasd_check->setChecked(wasd_on);
        if (sw2_wasd_up_edit != nullptr) {
            QSignalBlocker s1(sw2_wasd_up_edit);
            QSignalBlocker s2(sw2_wasd_down_edit);
            QSignalBlocker s3(sw2_wasd_left_edit);
            QSignalBlocker s4(sw2_wasd_right_edit);
            sw2_wasd_up_edit->setKeySequence(
                QKeySequence(Settings::values.switch2_pc_wasd_up.GetValue()));
            sw2_wasd_down_edit->setKeySequence(
                QKeySequence(Settings::values.switch2_pc_wasd_down.GetValue()));
            sw2_wasd_left_edit->setKeySequence(
                QKeySequence(Settings::values.switch2_pc_wasd_left.GetValue()));
            sw2_wasd_right_edit->setKeySequence(
                QKeySequence(Settings::values.switch2_pc_wasd_right.GetValue()));
            sw2_wasd_up_edit->setEnabled(wasd_on);
            sw2_wasd_down_edit->setEnabled(wasd_on);
            sw2_wasd_left_edit->setEnabled(wasd_on);
            sw2_wasd_right_edit->setEnabled(wasd_on);
        }
    }
    if (sw2_mouse_sens_spin != nullptr && sw2_mouse_sens_slider != nullptr) {
        QSignalBlocker sb1(sw2_mouse_sens_spin);
        QSignalBlocker sb2(sw2_mouse_sens_slider);
        const int v = std::clamp(Settings::values.sw2_mouse_sensitivity.GetValue(), 1, 1000);
        sw2_mouse_sens_spin->setValue(v);
        sw2_mouse_sens_slider->setValue(v);
    }
    if (sw2_liftoff_spin != nullptr && sw2_liftoff_slider != nullptr) {
        QSignalBlocker sb1(sw2_liftoff_spin);
        QSignalBlocker sb2(sw2_liftoff_slider);
        const int v = std::clamp(Settings::values.sw2_mouse_liftoff_threshold.GetValue(), 100, 2500);
        sw2_liftoff_spin->setValue(v);
        sw2_liftoff_slider->setValue(v);
    }
    if (sw2_smoothing_1000hz_check != nullptr) {
        QSignalBlocker sb(sw2_smoothing_1000hz_check);
        sw2_smoothing_1000hz_check->setChecked(
            Settings::values.sw2_mouse_smoothing_1000hz.GetValue());
    }
    if (sw2_stabilizer_combo != nullptr) {
        QSignalBlocker sb(sw2_stabilizer_combo);
        sw2_stabilizer_combo->setCurrentIndex(
            std::clamp(Settings::values.sw2_mouse_stabilizer.GetValue(), 0, 2));
    }
    if (sw2_gyro_mode_combo != nullptr) {
        QSignalBlocker sb(sw2_gyro_mode_combo);
        sw2_gyro_mode_combo->setCurrentIndex(
            std::clamp(Settings::values.sw2_gyro_mode.GetValue(), 0, 1));
    }
    if (sw2_horizon_lock_check != nullptr) {
        QSignalBlocker sb(sw2_horizon_lock_check);
        sw2_horizon_lock_check->setChecked(Settings::values.sw2_gyro_horizon_lock.GetValue());
    }
    if (sw2_djg_check != nullptr) {
        QSignalBlocker sb(sw2_djg_check);
        sw2_djg_check->setChecked(Settings::values.sw2_djg_enabled.GetValue());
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
