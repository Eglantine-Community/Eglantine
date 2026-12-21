// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "yuzu/configuration/configure_switch2.h"

#include <algorithm>
#include <array>

#include <QCheckBox>
#include <QComboBox>
#include <QDialogButtonBox>
#include <QFormLayout>
#include <QGroupBox>
#include <QHBoxLayout>
#include <QHeaderView>
#include <QLabel>
#include <QPushButton>
#include <QScrollArea>
#include <QSlider>
#include <QSpinBox>
#include <QTableWidget>
#include <QTimer>
#include <QVBoxLayout>

#include "common/settings.h"
#include "hid_core/frontend/emulated_controller.h"
#include "hid_core/hid_core.h"
#include "hid_core/hid_types.h"
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
#include "input_common/drivers/switch2_dsp.h"
#include "input_common/drivers/switch2_native.h"
#include "sw2_input_bridge.h"
#endif

namespace {

#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
struct ChordOption {
    const char* label;
    u32 mask;
};

constexpr std::array<ChordOption, 6> kChordOptions{{
    {"None", 0u},
    {"L + R", SW2_BTN_L | SW2_BTN_R},
    {"ZL + ZR", SW2_BTN_ZL | SW2_BTN_ZR},
    {"A + B", SW2_BTN_A | SW2_BTN_B},
    {"X + Y", SW2_BTN_X | SW2_BTN_Y},
    {"Plus + Minus", SW2_BTN_PLUS | SW2_BTN_MINUS},
}};

int ChordIndexForMask(u32 mask) {
    for (std::size_t i = 0; i < kChordOptions.size(); ++i) {
        if (kChordOptions[i].mask == mask) {
            return static_cast<int>(i);
        }
    }
    return 0;
}

u32 ChordMaskForIndex(int index) {
    if (index >= 0 && static_cast<std::size_t>(index) < kChordOptions.size()) {
        return kChordOptions[static_cast<std::size_t>(index)].mask;
    }
    return 0u;
}
#endif

void PopulateActionCombo(QComboBox* combo) {
    combo->addItems({
        QObject::tr("Native Switch 2 Button"),
        QObject::tr("A"),
        QObject::tr("B"),
        QObject::tr("X"),
        QObject::tr("Y"),
        QObject::tr("L"),
        QObject::tr("R"),
        QObject::tr("ZL"),
        QObject::tr("ZR"),
        QObject::tr("Plus (+)"),
        QObject::tr("Minus (-)"),
        QObject::tr("Left Stick Click"),
        QObject::tr("Right Stick Click"),
        QObject::tr("D-Pad Up"),
        QObject::tr("D-Pad Down"),
        QObject::tr("D-Pad Left"),
        QObject::tr("D-Pad Right"),
        QObject::tr("SL"),
        QObject::tr("SR"),
        QObject::tr("Custom Chord / Macro"),
        QObject::tr("DJG Trigger"),
        QObject::tr("Mouse Sensitivity Cycle (Low/Med/High/Off)"),
        QObject::tr("Right-Only Mouse Overlay Toggle"),
    });
}

void PopulateChordCombo(QComboBox* combo) {
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    for (const auto& opt : kChordOptions) {
        combo->addItem(QString::fromUtf8(opt.label));
    }
#else
    combo->addItem(QObject::tr("None"));
#endif
}

QHBoxLayout* MakeSliderRow(QSlider*& slider, QSpinBox*& spin, int min_v, int max_v,
                           const QString& suffix) {
    auto* row = new QHBoxLayout;
    row->setSpacing(8);
    slider = new QSlider(Qt::Horizontal);
    slider->setRange(min_v, max_v);
    spin = new QSpinBox;
    spin->setRange(min_v, max_v);
    if (!suffix.isEmpty()) {
        spin->setSuffix(suffix);
    }
    QObject::connect(slider, &QSlider::valueChanged, spin, &QSpinBox::setValue);
    QObject::connect(spin, qOverload<int>(&QSpinBox::valueChanged), slider, &QSlider::setValue);
    row->addWidget(slider, 1);
    row->addWidget(spin);
    return row;
}

}

QString ToggleSwitch2JoyConJoinSplit(Core::HID::HIDCore& hid_core) {
    auto* p1 = hid_core.GetEmulatedController(Core::HID::NpadIdType::Player1);
    auto* p2 = hid_core.GetEmulatedController(Core::HID::NpadIdType::Player2);
    if (p1 == nullptr || p2 == nullptr) {
        return QObject::tr("Unable to access Player 1 / Player 2 controllers.");
    }

    const auto p1_style = p1->GetNpadStyleIndex();
    const bool currently_split = p1_style == Core::HID::NpadStyleIndex::JoyconLeft &&
                                 p2->IsConnected() &&
                                 p2->GetNpadStyleIndex() == Core::HID::NpadStyleIndex::JoyconRight;

    if (currently_split) {
        p2->Disconnect();
        p1->SetNpadStyleIndex(Core::HID::NpadStyleIndex::JoyconDual);
        p1->Connect();
        p1->SaveCurrentConfig();
        p2->SaveCurrentConfig();
        return QObject::tr("Joined: Player 1 set to Dual Joy-Con 2.");
    }

    p1->SetNpadStyleIndex(Core::HID::NpadStyleIndex::JoyconLeft);
    p1->Connect();
    p2->SetNpadStyleIndex(Core::HID::NpadStyleIndex::JoyconRight);
    p2->Connect();
    p1->SaveCurrentConfig();
    p2->SaveCurrentConfig();
    return QObject::tr("Split: Player 1 = Left Joy-Con 2, Player 2 = Right Joy-Con 2.");
}

ConfigureSwitch2::ConfigureSwitch2(QWidget* parent, Core::HID::HIDCore& hid_core_)
    : QDialog(parent), hid_core{hid_core_} {
    setWindowTitle(tr("Switch 2 Controllers (BLE / USB, Mouse, Gyro & HD Rumble 2)"));
    setMinimumSize(640, 560);

    auto* root = new QVBoxLayout(this);
    root->setContentsMargins(12, 12, 12, 12);
    root->setSpacing(10);

    auto* content = new QWidget;
    auto* content_layout = new QVBoxLayout(content);
    content_layout->setSpacing(10);

    auto* devices_group = new QGroupBox(tr("Devices & Pairing"));
    auto* devices_layout = new QVBoxLayout(devices_group);
    auto* dev_btn_row = new QHBoxLayout;
    auto* scan_btn = new QPushButton(tr("Scan && Pair Switch 2"));
    auto* join_split_btn = new QPushButton(tr("Join / Split Joy-Con 2 Pair"));
    auto* sleep_btn = new QPushButton(tr("Put Switch 2 Controllers to Sleep"));
    auto_connect_check = new QCheckBox(tr("Auto-Connect Saved Controllers on Launch"));
    dev_btn_row->addWidget(scan_btn);
    dev_btn_row->addWidget(join_split_btn);
    dev_btn_row->addWidget(sleep_btn);
    dev_btn_row->addWidget(auto_connect_check, 1);
    devices_layout->addLayout(dev_btn_row);

    auto* power_backend_form = new QFormLayout;
#ifdef _WIN32
    ble_backend_combo = new QComboBox;
    ble_backend_combo->addItems({tr("Standard WinRT (No Driver)"),
                                 tr("WinUSB Direct HCI (133 Hz Spare CSR8510 Dongle)")});
    power_backend_form->addRow(tr("Windows BLE Backend:"), ble_backend_combo);
#endif

    auto* sleep_row = new QHBoxLayout;
    sleep_on_exit_check = new QCheckBox(tr("Sleep Controllers on Exit / PC Sleep"));
    inactivity_sleep_combo = new QComboBox;
    inactivity_sleep_combo->addItems(
        {tr("Off"), tr("5 min"), tr("10 min"), tr("15 min"), tr("30 min")});
    sleep_row->addWidget(sleep_on_exit_check, 1);
    sleep_row->addWidget(new QLabel(tr("Inactivity Sleep:")));
    sleep_row->addWidget(inactivity_sleep_combo);
    power_backend_form->addRow(sleep_row);
    devices_layout->addLayout(power_backend_form);

    pair_status_label = new QLabel(tr("Ready"));
    devices_layout->addWidget(pair_status_label);

    diag_status_label = new QLabel(tr("BLE Diagnostics: checking..."));
    diag_status_label->setWordWrap(true);
    devices_layout->addWidget(diag_status_label);

    devices_table = new QTableWidget(0, 8);
    devices_table->setHorizontalHeaderLabels(
        {tr("Controller"), tr("Transport"), tr("Rate (Hz)"), tr("CI (ms)"),
         tr("Avg/Worst Gap (ms)"), tr("Stalls/min"), tr("Battery"), tr("Mouse Surface")});
    devices_table->setEditTriggers(QAbstractItemView::NoEditTriggers);
    devices_table->setSelectionMode(QAbstractItemView::NoSelection);
    devices_table->verticalHeader()->setVisible(false);
    devices_table->horizontalHeader()->setSectionResizeMode(QHeaderView::Stretch);
    devices_table->setMinimumHeight(110);
    devices_layout->addWidget(devices_table);

    auto* rumble_test_row = new QHBoxLayout;
    auto add_test_btn = [&](const QString& label, int kind_val) {
        auto* btn = new QPushButton(label);
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
        connect(btn, &QPushButton::clicked, this, [kind_val] {
            InputCommon::RunSwitch2RumbleTest(static_cast<InputCommon::Sw2RumbleTestKind>(kind_val));
        });
#else
        btn->setEnabled(false);
#endif
        rumble_test_row->addWidget(btn);
    };
    add_test_btn(tr("5-Part Check"), 6);
    add_test_btn(tr("Test Left"), 0);
    add_test_btn(tr("Test Right"), 1);
    add_test_btn(tr("Test Pro 2"), 2);
    add_test_btn(tr("Test Both (Sync)"), 3);
    add_test_btn(tr("Test 1-Up"), 4);
    add_test_btn(tr("Test Coin"), 5);
    auto* stop_rumble_btn = new QPushButton(tr("Stop"));
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    connect(stop_rumble_btn, &QPushButton::clicked, this,
            [] { InputCommon::StopSwitch2RumbleAll(); });
#else
    stop_rumble_btn->setEnabled(false);
#endif
    rumble_test_row->addWidget(stop_rumble_btn);
    devices_layout->addLayout(rumble_test_row);
    content_layout->addWidget(devices_group);

    auto* mouse_group = new QGroupBox(tr("Joy-Con 2 Optical Mouse Mode"));
    auto* mouse_form = new QFormLayout(mouse_group);
    mouse_enabled_check = new QCheckBox(tr("Enable Physical Joy-Con 2 Optical Mouse Sensor"));
    mouse_form->addRow(mouse_enabled_check);

    mouse_mode_combo = new QComboBox;
    mouse_mode_combo->addItems({tr("Off"), tr("Auto Surface Detect (Default)"), tr("Always On"),
                                tr("Right-Only Hybrid Overlay")});
    mouse_form->addRow(tr("Mode:"), mouse_mode_combo);
    mouse_form->addRow(tr("Sensitivity (25% = 0.25x, 300% = 3.00x):"),
                       MakeSliderRow(mouse_sens_slider, mouse_sens_spin, 25, 300,
                                     QStringLiteral("%")));

    mouse_stab_combo = new QComboBox;
    mouse_stab_combo->addItems({tr("Raw"), tr("Stable"), tr("VStable")});
    mouse_form->addRow(tr("Optical Stabilizer:"), mouse_stab_combo);

    mouse_1000hz_check = new QCheckBox(tr("1000 Hz Optical Mouse Smoothing"));
    mouse_form->addRow(mouse_1000hz_check);
    mouse_form->addRow(tr("Lift-Off Threshold:"),
                       MakeSliderRow(mouse_liftoff_slider, mouse_liftoff_spin, 100, 2500, {}));
    content_layout->addWidget(mouse_group);

    auto* gyro_group = new QGroupBox(tr("9-Axis / 6-Axis Gyro && Dual Joy-Con Gyro (DJG)"));
    auto* gyro_form = new QFormLayout(gyro_group);
    gyro_mode_combo = new QComboBox;
    gyro_mode_combo->addItems({tr("6-Axis Only (ICM-42670-P)"),
                               tr("9-Axis Assist (AK09919C Magnetometer)")});
    gyro_form->addRow(tr("Gyro Mode:"), gyro_mode_combo);

    horizon_lock_check = new QCheckBox(tr("Horizon Lock (Roll Compensation)"));
    gyro_form->addRow(horizon_lock_check);
    gyro_form->addRow(tr("Soft Deadzone (0.1 deg/s steps):"),
                      MakeSliderRow(soft_dz_slider, soft_dz_spin, 0, 50, {}));

    djg_enabled_check = new QCheckBox(tr("Enable Dual Joy-Con Gyro (DJG) Fusion"));
    gyro_form->addRow(djg_enabled_check);
    djg_dom_combo = new QComboBox;
    djg_dom_combo->addItems({tr("Left"), tr("Right"), tr("None (Additive)")});
    gyro_form->addRow(tr("DJG Dominant Side:"), djg_dom_combo);
    djg_trigger_combo = new QComboBox;
    djg_trigger_combo->addItems(
        {tr("Switch Dominant Side"), tr("Switch Gyro Side"), tr("Single Side Toggle")});
    gyro_form->addRow(tr("DJG Trigger Action:"), djg_trigger_combo);

    auto* cal_row = new QHBoxLayout;
    auto* cal_gyro_btn = new QPushButton(tr("Calibrate Gyro (2 s Stationary)"));
    auto* cal_mag_btn = new QPushButton(tr("Calibrate Magnetometer (Figure-8)"));
    cal_row->addWidget(cal_gyro_btn);
    cal_row->addWidget(cal_mag_btn);
    gyro_form->addRow(cal_row);
    cal_status_label = new QLabel(tr("Calibration status: Idle"));
    gyro_form->addRow(cal_status_label);
    content_layout->addWidget(gyro_group);

    auto* btn_group = new QGroupBox(tr("Programmable GL, GR && C Buttons"));
    auto* btn_form = new QFormLayout(btn_group);
    btn_preset_combo = new QComboBox;
    btn_preset_combo->addItems(
        {tr("Default Native"), tr("Shooter (GL=B, GR=R3, C=Sens Cycle)"),
         tr("Action (GL=L, GR=R, C=DJG)"), tr("Mouse Hybrid (GL=L, GR=R, C=Right Overlay)")});
    btn_form->addRow(tr("Quick Preset:"), btn_preset_combo);

    auto make_btn_row = [&](QComboBox*& act, QComboBox*& chord) {
        auto* row = new QHBoxLayout;
        act = new QComboBox;
        chord = new QComboBox;
        PopulateActionCombo(act);
        PopulateChordCombo(chord);
        row->addWidget(act, 2);
        row->addWidget(chord, 1);
        return row;
    };
    btn_form->addRow(tr("GL Action / Chord:"), make_btn_row(gl_action_combo, gl_chord_combo));
    btn_form->addRow(tr("GR Action / Chord:"), make_btn_row(gr_action_combo, gr_chord_combo));
    btn_form->addRow(tr("C Action / Chord:"), make_btn_row(c_action_combo, c_chord_combo));
    content_layout->addWidget(btn_group);

    auto* stick_rumble_group = new QGroupBox(tr("Sticks && Native HD Rumble 2 Gains"));
    auto* sr_form = new QFormLayout(stick_rumble_group);
    sr_form->addRow(tr("Stick Radial Deadzone:"),
                    MakeSliderRow(stick_dz_slider, stick_dz_spin, 0, 20, QStringLiteral("%")));
    sr_form->addRow(tr("Joy-Con 2 HD Rumble 2 Gain:"),
                    MakeSliderRow(jc2_gain_slider, jc2_gain_spin, 0, 1000, QStringLiteral("%")));
    sr_form->addRow(
        tr("Pro Controller 2 HD Rumble 2 Gain:"),
        MakeSliderRow(pro2_gain_slider, pro2_gain_spin, 0, 1000, QStringLiteral("%")));
    content_layout->addWidget(stick_rumble_group);
    content_layout->addStretch(1);

    auto* scroll = new QScrollArea;
    scroll->setWidget(content);
    scroll->setWidgetResizable(true);
    scroll->setFrameShape(QFrame::NoFrame);
    root->addWidget(scroll, 1);

    auto* footer = new QHBoxLayout;
    auto* defaults_btn = new QPushButton(tr("Restore Defaults"));
    auto* button_box = new QDialogButtonBox(QDialogButtonBox::Ok | QDialogButtonBox::Cancel);
    footer->addWidget(defaults_btn);
    footer->addStretch(1);
    footer->addWidget(button_box);
    root->addLayout(footer);

    connect(scan_btn, &QPushButton::clicked, this, [this] {
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
        InputCommon::TriggerSwitch2ActiveScan(6000);
        pair_status_label->setText(tr("Scanning for Switch 2 controllers (6 s)..."));
#else
        pair_status_label->setText(tr("Switch 2 native bridge not compiled in this build."));
#endif
    });
    connect(join_split_btn, &QPushButton::clicked, this, [this] {
        pair_status_label->setText(ToggleSwitch2JoyConJoinSplit(hid_core));
    });
    connect(sleep_btn, &QPushButton::clicked, this, [this] {
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
        InputCommon::SleepSwitch2Controllers();
        pair_status_label->setText(tr("Sent sleep command to connected Switch 2 controllers."));
#endif
    });
    connect(cal_gyro_btn, &QPushButton::clicked, this, [this] {
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
        InputCommon::StartSwitch2GyroCalibration();
        cal_status_label->setText(tr("Calibration status: Keep controllers stationary for 2 s..."));
#endif
    });
    connect(cal_mag_btn, &QPushButton::clicked, this, [this] {
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
        InputCommon::StartSwitch2MagCalibration();
        cal_status_label->setText(
            tr("Calibration status: Move controllers in Figure-8 for 7 s..."));
#endif
    });
    connect(btn_preset_combo, qOverload<int>(&QComboBox::activated), this,
            &ConfigureSwitch2::ApplyButtonPreset);
    connect(gl_action_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            &ConfigureSwitch2::UpdateChordEnabledState);
    connect(gr_action_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            &ConfigureSwitch2::UpdateChordEnabledState);
    connect(c_action_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            &ConfigureSwitch2::UpdateChordEnabledState);

    const auto live_apply = [this] { ApplyConfiguration(); };
    connect(auto_connect_check, &QCheckBox::toggled, this, live_apply);
    if (ble_backend_combo != nullptr) {
        connect(ble_backend_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
                live_apply);
    }
    connect(sleep_on_exit_check, &QCheckBox::toggled, this, live_apply);
    connect(inactivity_sleep_combo, qOverload<int>(&QComboBox::currentIndexChanged), this,
            live_apply);
    connect(mouse_enabled_check, &QCheckBox::toggled, this, live_apply);
    connect(mouse_mode_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(mouse_sens_spin, qOverload<int>(&QSpinBox::valueChanged), this, live_apply);
    connect(mouse_stab_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(mouse_1000hz_check, &QCheckBox::toggled, this, live_apply);
    connect(mouse_liftoff_spin, qOverload<int>(&QSpinBox::valueChanged), this, live_apply);
    connect(gyro_mode_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(horizon_lock_check, &QCheckBox::toggled, this, live_apply);
    connect(soft_dz_spin, qOverload<int>(&QSpinBox::valueChanged), this, live_apply);
    connect(djg_enabled_check, &QCheckBox::toggled, this, live_apply);
    connect(djg_dom_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(djg_trigger_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(gl_action_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(gl_chord_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(gr_action_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(gr_chord_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(c_action_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(c_chord_combo, qOverload<int>(&QComboBox::currentIndexChanged), this, live_apply);
    connect(stick_dz_spin, qOverload<int>(&QSpinBox::valueChanged), this, live_apply);
    connect(jc2_gain_spin, qOverload<int>(&QSpinBox::valueChanged), this, live_apply);
    connect(pro2_gain_spin, qOverload<int>(&QSpinBox::valueChanged), this, live_apply);

    connect(defaults_btn, &QPushButton::clicked, this, &ConfigureSwitch2::RestoreDefaults);
    connect(button_box, &QDialogButtonBox::accepted, this, [this] {
        ApplyConfiguration();
        accept();
    });
    connect(button_box, &QDialogButtonBox::rejected, this, &QDialog::reject);

    LoadConfiguration();

    refresh_timer = new QTimer(this);
    connect(refresh_timer, &QTimer::timeout, this, &ConfigureSwitch2::RefreshLiveDevices);
    refresh_timer->start(500);
    RefreshLiveDevices();
}

ConfigureSwitch2::~ConfigureSwitch2() = default;

void ConfigureSwitch2::LoadConfiguration() {
    QSignalBlocker b1(auto_connect_check);
    QSignalBlocker b1b(ble_backend_combo);
    QSignalBlocker b1c(sleep_on_exit_check);
    QSignalBlocker b1d(inactivity_sleep_combo);
    QSignalBlocker b2(mouse_enabled_check);
    QSignalBlocker b3(mouse_mode_combo);
    QSignalBlocker b4(mouse_sens_spin);
    QSignalBlocker b5(mouse_stab_combo);
    QSignalBlocker b6(mouse_1000hz_check);
    QSignalBlocker b7(mouse_liftoff_spin);
    QSignalBlocker b8(gyro_mode_combo);
    QSignalBlocker b9(horizon_lock_check);
    QSignalBlocker b10(soft_dz_spin);
    QSignalBlocker b11(djg_enabled_check);
    QSignalBlocker b12(djg_dom_combo);
    QSignalBlocker b13(djg_trigger_combo);
    QSignalBlocker b14(btn_preset_combo);
    QSignalBlocker b15(gl_action_combo);
    QSignalBlocker b16(gl_chord_combo);
    QSignalBlocker b17(gr_action_combo);
    QSignalBlocker b18(gr_chord_combo);
    QSignalBlocker b19(c_action_combo);
    QSignalBlocker b20(c_chord_combo);
    QSignalBlocker b21(stick_dz_spin);
    QSignalBlocker b22(jc2_gain_spin);
    QSignalBlocker b23(pro2_gain_spin);

    auto_connect_check->setChecked(Settings::values.sw2_auto_connect.GetValue());
    if (ble_backend_combo != nullptr) {
        ble_backend_combo->setCurrentIndex(
            std::clamp(Settings::values.sw2_ble_backend.GetValue(), 0, 1));
    }
    sleep_on_exit_check->setChecked(Settings::values.sw2_sleep_on_exit.GetValue());
    const int inact = Settings::values.sw2_inactivity_sleep_min.GetValue();
    const int inact_idx = (inact <= 0) ? 0 : (inact <= 5) ? 1 : (inact <= 10) ? 2 : (inact <= 15) ? 3 : 4;
    inactivity_sleep_combo->setCurrentIndex(inact_idx);
    mouse_enabled_check->setChecked(Settings::values.sw2_mouse_enabled.GetValue());
    mouse_mode_combo->setCurrentIndex(std::clamp(Settings::values.sw2_mouse_mode.GetValue(), 0, 3));
    mouse_sens_spin->setValue(
        std::clamp(Settings::values.sw2_mouse_sensitivity.GetValue(), 25, 300));
    mouse_sens_slider->setValue(mouse_sens_spin->value());
    mouse_stab_combo->setCurrentIndex(
        std::clamp(Settings::values.sw2_mouse_stabilizer.GetValue(), 0, 2));
    mouse_1000hz_check->setChecked(Settings::values.sw2_mouse_smoothing_1000hz.GetValue());
    mouse_liftoff_spin->setValue(
        std::clamp(Settings::values.sw2_mouse_liftoff_threshold.GetValue(), 100, 2500));
    mouse_liftoff_slider->setValue(mouse_liftoff_spin->value());

    gyro_mode_combo->setCurrentIndex(std::clamp(Settings::values.sw2_gyro_mode.GetValue(), 0, 1));
    horizon_lock_check->setChecked(Settings::values.sw2_gyro_horizon_lock.GetValue());
    soft_dz_spin->setValue(std::clamp(Settings::values.sw2_gyro_soft_deadzone.GetValue(), 0, 50));
    soft_dz_slider->setValue(soft_dz_spin->value());
    djg_enabled_check->setChecked(Settings::values.sw2_djg_enabled.GetValue());
    djg_dom_combo->setCurrentIndex(
        std::clamp(Settings::values.sw2_djg_dominant_side.GetValue(), 0, 2));
    djg_trigger_combo->setCurrentIndex(
        std::clamp(Settings::values.sw2_djg_trigger_action.GetValue(), 0, 2));

    btn_preset_combo->setCurrentIndex(std::clamp(Settings::values.sw2_btn_preset.GetValue(), 0, 3));
    gl_action_combo->setCurrentIndex(
        std::clamp(Settings::values.sw2_btn_gl_action.GetValue(), 0, 22));
    gr_action_combo->setCurrentIndex(
        std::clamp(Settings::values.sw2_btn_gr_action.GetValue(), 0, 22));
    c_action_combo->setCurrentIndex(
        std::clamp(Settings::values.sw2_btn_c_action.GetValue(), 0, 22));
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    gl_chord_combo->setCurrentIndex(ChordIndexForMask(Settings::values.sw2_btn_gl_chord.GetValue()));
    gr_chord_combo->setCurrentIndex(ChordIndexForMask(Settings::values.sw2_btn_gr_chord.GetValue()));
    c_chord_combo->setCurrentIndex(ChordIndexForMask(Settings::values.sw2_btn_c_chord.GetValue()));
#endif

    stick_dz_spin->setValue(std::clamp(Settings::values.sw2_stick_deadzone.GetValue(), 0, 20));
    stick_dz_slider->setValue(stick_dz_spin->value());
    jc2_gain_spin->setValue(std::clamp(Settings::values.sw2_jc2_rumble_gain.GetValue(), 0, 1000));
    jc2_gain_slider->setValue(jc2_gain_spin->value());
    pro2_gain_spin->setValue(std::clamp(Settings::values.sw2_pro2_rumble_gain.GetValue(), 0, 1000));
    pro2_gain_slider->setValue(pro2_gain_spin->value());

    UpdateChordEnabledState();
}

void ConfigureSwitch2::ApplyConfiguration() {
    Settings::values.sw2_auto_connect.SetValue(auto_connect_check->isChecked());
    if (ble_backend_combo != nullptr) {
        Settings::values.sw2_ble_backend.SetValue(ble_backend_combo->currentIndex());
    }
    Settings::values.sw2_sleep_on_exit.SetValue(sleep_on_exit_check->isChecked());
    static constexpr std::array<int, 5> kInactivityMinutes{0, 5, 10, 15, 30};
    Settings::values.sw2_inactivity_sleep_min.SetValue(
        kInactivityMinutes[static_cast<std::size_t>(
            std::clamp(inactivity_sleep_combo->currentIndex(), 0, 4))]);
    Settings::values.sw2_mouse_enabled.SetValue(mouse_enabled_check->isChecked());
    Settings::values.sw2_mouse_mode.SetValue(mouse_mode_combo->currentIndex());
    Settings::values.sw2_mouse_sensitivity.SetValue(mouse_sens_spin->value());
    Settings::values.sw2_mouse_stabilizer.SetValue(mouse_stab_combo->currentIndex());
    Settings::values.sw2_mouse_smoothing_1000hz.SetValue(mouse_1000hz_check->isChecked());
    Settings::values.sw2_mouse_liftoff_threshold.SetValue(mouse_liftoff_spin->value());

    Settings::values.sw2_gyro_mode.SetValue(gyro_mode_combo->currentIndex());
    Settings::values.sw2_gyro_horizon_lock.SetValue(horizon_lock_check->isChecked());
    Settings::values.sw2_gyro_soft_deadzone.SetValue(soft_dz_spin->value());
    Settings::values.sw2_djg_enabled.SetValue(djg_enabled_check->isChecked());
    Settings::values.sw2_djg_dominant_side.SetValue(djg_dom_combo->currentIndex());
    Settings::values.sw2_djg_trigger_action.SetValue(djg_trigger_combo->currentIndex());

    Settings::values.sw2_btn_preset.SetValue(btn_preset_combo->currentIndex());
    Settings::values.sw2_btn_gl_action.SetValue(gl_action_combo->currentIndex());
    Settings::values.sw2_btn_gr_action.SetValue(gr_action_combo->currentIndex());
    Settings::values.sw2_btn_c_action.SetValue(c_action_combo->currentIndex());
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    Settings::values.sw2_btn_gl_chord.SetValue(ChordMaskForIndex(gl_chord_combo->currentIndex()));
    Settings::values.sw2_btn_gr_chord.SetValue(ChordMaskForIndex(gr_chord_combo->currentIndex()));
    Settings::values.sw2_btn_c_chord.SetValue(ChordMaskForIndex(c_chord_combo->currentIndex()));
#endif

    Settings::values.sw2_stick_deadzone.SetValue(stick_dz_spin->value());
    Settings::values.sw2_jc2_rumble_gain.SetValue(jc2_gain_spin->value());
    Settings::values.sw2_pro2_rumble_gain.SetValue(pro2_gain_spin->value());
    Settings::values.sw2_rumble_gain.SetValue(jc2_gain_spin->value());

#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    InputCommon::ApplySwitch2LiveSettings();
#endif
}

void ConfigureSwitch2::RestoreDefaults() {
    auto_connect_check->setChecked(true);
    if (ble_backend_combo != nullptr) {
        ble_backend_combo->setCurrentIndex(0);
    }
    sleep_on_exit_check->setChecked(true);
    inactivity_sleep_combo->setCurrentIndex(3);
    mouse_enabled_check->setChecked(true);
    mouse_mode_combo->setCurrentIndex(1);
    mouse_sens_spin->setValue(100);
    mouse_stab_combo->setCurrentIndex(1);
    mouse_1000hz_check->setChecked(true);
    mouse_liftoff_spin->setValue(1000);
    gyro_mode_combo->setCurrentIndex(1);
    horizon_lock_check->setChecked(false);
    soft_dz_spin->setValue(0);
    djg_enabled_check->setChecked(false);
    djg_dom_combo->setCurrentIndex(1);
    djg_trigger_combo->setCurrentIndex(0);
    btn_preset_combo->setCurrentIndex(0);
    ApplyButtonPreset(0);
    stick_dz_spin->setValue(5);
    jc2_gain_spin->setValue(100);
    pro2_gain_spin->setValue(100);
    ApplyConfiguration();
}

void ConfigureSwitch2::ApplyButtonPreset(int preset_index) {
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    const auto cfg = InputCommon::Sw2ExtraButtonMapper::ConfigForPreset(
        static_cast<InputCommon::Sw2ButtonPreset>(std::clamp(preset_index, 0, 3)));
    gl_action_combo->setCurrentIndex(static_cast<int>(cfg.gl_action));
    gr_action_combo->setCurrentIndex(static_cast<int>(cfg.gr_action));
    c_action_combo->setCurrentIndex(static_cast<int>(cfg.c_action));
    gl_chord_combo->setCurrentIndex(ChordIndexForMask(cfg.gl_chord_mask));
    gr_chord_combo->setCurrentIndex(ChordIndexForMask(cfg.gr_chord_mask));
    c_chord_combo->setCurrentIndex(ChordIndexForMask(cfg.c_chord_mask));
    UpdateChordEnabledState();
    ApplyConfiguration();
#else
    (void)preset_index;
#endif
}

void ConfigureSwitch2::UpdateChordEnabledState() {
    gl_chord_combo->setEnabled(gl_action_combo->currentIndex() == 19);
    gr_chord_combo->setEnabled(gr_action_combo->currentIndex() == 19);
    c_chord_combo->setEnabled(c_action_combo->currentIndex() == 19);
}

void ConfigureSwitch2::RefreshLiveDevices() {
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    const auto infos = InputCommon::GetSwitch2DeviceInfos();
    devices_table->setRowCount(static_cast<int>(infos.size()));
    for (int i = 0; i < static_cast<int>(infos.size()); ++i) {
        const auto& d = infos[static_cast<std::size_t>(i)];
        devices_table->setItem(
            i, 0,
            new QTableWidgetItem(
                QStringLiteral("P%1 %2").arg(d.port + 1).arg(QString::fromStdString(d.name))));
#ifdef __APPLE__
        const QString ble_label = tr("CoreBluetooth");
#elif defined(__linux__)
        const QString ble_label = tr("BlueZ");
#else
        const QString ble_label = tr("BLE");
#endif
        const QString tr_str = (d.transport == SW2_TRANSPORT_USB)             ? tr("USB")
                               : (d.transport == SW2_TRANSPORT_BLE_WINUSB_HCI) ? tr("WinUSB HCI")
                                                                               : ble_label;
        devices_table->setItem(i, 1, new QTableWidgetItem(tr_str));
        devices_table->setItem(i, 2,
                               new QTableWidgetItem(QString::number(d.polling_hz, 'f', 1)));
        devices_table->setItem(i, 3, new QTableWidgetItem(QString::number(d.ci_ms, 'f', 2)));
        devices_table->setItem(
            i, 4,
            new QTableWidgetItem(QStringLiteral("%1 / %2")
                                     .arg(d.avg_gap_ms, 0, 'f', 1)
                                     .arg(d.worst_gap_ms, 0, 'f', 0)));
        devices_table->setItem(i, 5, new QTableWidgetItem(QString::number(d.stalls_per_min)));
        devices_table->setItem(
            i, 6,
            new QTableWidgetItem(QStringLiteral("%1%%2")
                                     .arg(d.battery_percent)
                                     .arg(d.charging ? tr(" (Chg)") : QString{})));
        const bool is_jc2 =
            (d.kind == SW2_KIND_JOYCON2_LEFT || d.kind == SW2_KIND_JOYCON2_RIGHT);
        devices_table->setItem(
            i, 7,
            new QTableWidgetItem(is_jc2 ? (d.on_surface ? tr("On Surface") : tr("Lifted"))
                                        : tr("N/A")));
    }
    diag_status_label->setText(
        tr("BLE Diagnostics: %1")
            .arg(QString::fromStdString(InputCommon::GetSwitch2DiagnosticsText())));
    cal_status_label->setText(
        tr("Calibration status: %1")
            .arg(QString::fromStdString(InputCommon::GetSwitch2CalibrationStatus())));
#endif
}
