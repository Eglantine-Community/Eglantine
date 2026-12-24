// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2022 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <algorithm>
#include <memory>
#include <QKeyEvent>
#include <QMenu>
#include <QMouseEvent>
#include <QQuickWidget>
#include <QTimer>
#include <QUrl>
#include <fmt/ranges.h>

#include "common/settings.h"
#include "hid_core/frontend/emulated_controller.h"
#include "hid_core/hid_core.h"
#include "input_common/drivers/keyboard.h"
#include "input_common/drivers/mouse.h"
#include "input_common/main.h"
#include "qt_common/config/qt_config.h"
#include "yuzu/bootmanager.h"
#include "yuzu/configuration/configure_ringcon.h"
#include "yuzu/util/qml_menu.h"
#include "yuzu/util/qml_message_box.h"

const std::array<std::string, ConfigureRingController::ANALOG_SUB_BUTTONS_NUM>
    ConfigureRingController::analog_sub_buttons{{
        "left",
        "right",
    }};

namespace {

QString GetKeyName(int key_code) {
    switch (key_code) {
    case Qt::Key_Shift:
        return QObject::tr("Shift");
    case Qt::Key_Control:
        return QObject::tr("Ctrl");
    case Qt::Key_Alt:
        return QObject::tr("Alt");
    case Qt::Key_Meta:
        return {};
    default:
        return QKeySequence(key_code).toString();
    }
}

QString GetButtonName(Common::Input::ButtonNames button_name) {
    switch (button_name) {
    case Common::Input::ButtonNames::ButtonLeft:
        return QObject::tr("Left");
    case Common::Input::ButtonNames::ButtonRight:
        return QObject::tr("Right");
    case Common::Input::ButtonNames::ButtonDown:
        return QObject::tr("Down");
    case Common::Input::ButtonNames::ButtonUp:
        return QObject::tr("Up");
    case Common::Input::ButtonNames::TriggerZ:
        return QObject::tr("Z");
    case Common::Input::ButtonNames::TriggerR:
        return QObject::tr("R");
    case Common::Input::ButtonNames::TriggerL:
        return QObject::tr("L");
    case Common::Input::ButtonNames::ButtonA:
        return QObject::tr("A");
    case Common::Input::ButtonNames::ButtonB:
        return QObject::tr("B");
    case Common::Input::ButtonNames::ButtonX:
        return QObject::tr("X");
    case Common::Input::ButtonNames::ButtonY:
        return QObject::tr("Y");
    case Common::Input::ButtonNames::ButtonStart:
        return QObject::tr("Start");
    case Common::Input::ButtonNames::L1:
        return QObject::tr("L1");
    case Common::Input::ButtonNames::L2:
        return QObject::tr("L2");
    case Common::Input::ButtonNames::L3:
        return QObject::tr("L3");
    case Common::Input::ButtonNames::R1:
        return QObject::tr("R1");
    case Common::Input::ButtonNames::R2:
        return QObject::tr("R2");
    case Common::Input::ButtonNames::R3:
        return QObject::tr("R3");
    case Common::Input::ButtonNames::Circle:
        return QObject::tr("Circle");
    case Common::Input::ButtonNames::Cross:
        return QObject::tr("Cross");
    case Common::Input::ButtonNames::Square:
        return QObject::tr("Square");
    case Common::Input::ButtonNames::Triangle:
        return QObject::tr("Triangle");
    case Common::Input::ButtonNames::Share:
        return QObject::tr("Share");
    case Common::Input::ButtonNames::Options:
        return QObject::tr("Options");
    default:
        return QObject::tr("[undefined]");
    }
}

void SetAnalogParam(const Common::ParamPackage& input_param, Common::ParamPackage& analog_param,
                    const std::string& button_name) {
    if (input_param.Has("axis_x") && input_param.Has("axis_y")) {
        analog_param = input_param;
        return;
    }
    if (!analog_param.Has("engine") || analog_param.Has("axis_x") || analog_param.Has("axis_y")) {
        analog_param = {
            {"engine", "analog_from_button"},
        };
    }
    analog_param.Set(button_name, input_param.Serialize());
}
}

ConfigureRingController::ConfigureRingController(QWidget* parent,
                                                 InputCommon::InputSubsystem* input_subsystem_,
                                                 Core::HID::HIDCore& hid_core_)
    : QmlDialog(parent), timeout_timer(std::make_unique<QTimer>()),
      poll_timer(std::make_unique<QTimer>()), input_subsystem{input_subsystem_} {
    setObjectName(QStringLiteral("ConfigureRingController"));
    setWindowTitle(tr("Configure Ring Controller"));
    sensor_text = tr("Not connected");
    enable_text = tr("Enable");

    emulated_controller = hid_core_.GetEmulatedController(Core::HID::NpadIdType::Player1);
    emulated_controller->SaveCurrentConfig();
    emulated_controller->EnableConfiguration();

    Core::HID::ControllerUpdateCallback engine_callback{
        .on_change = [this](Core::HID::ControllerTriggerType type) { ControllerUpdate(type); },
        .is_npad_service = false,
    };
    callback_key = emulated_controller->SetCallback(engine_callback);
    is_controller_set = true;

    timeout_timer->setSingleShot(true);
    connect(timeout_timer.get(), &QTimer::timeout, this, [this] { SetPollingResult({}, true); });

    connect(poll_timer.get(), &QTimer::timeout, this, [this] {
        const auto& params = input_subsystem->GetNextInput();
        if (params.Has("engine") && IsInputAcceptable(params)) {
            SetPollingResult(params, false);
        }
    });

    LoadConfiguration();

    Expose(QStringLiteral("ringcon"), this);
    LoadQml(QUrl{QStringLiteral("qrc:/qml/ConfigureRingcon.qml")});
    View()->installEventFilter(this);
}

ConfigureRingController::~ConfigureRingController() {
    emulated_controller->SetPollingMode(Core::HID::EmulatedDeviceIndex::RightIndex,
                                        Common::Input::PollingMode::Active);
    emulated_controller->DisableConfiguration();

    if (is_controller_set) {
        emulated_controller->DeleteCallback(callback_key);
        is_controller_set = false;
    }
}

void ConfigureRingController::changeEvent(QEvent* event) {
    if (event->type() == QEvent::LanguageChange) {
        setWindowTitle(tr("Configure Ring Controller"));
        UpdateUI();
    }
    QmlDialog::changeEvent(event);
}

void ConfigureRingController::UpdateUI() {
    const Common::ParamPackage param = emulated_controller->GetRingParam();
    for (int sub_button_id = 0; sub_button_id < ANALOG_SUB_BUTTONS_NUM; ++sub_button_id) {
        analog_texts[static_cast<std::size_t>(sub_button_id)] =
            AnalogToText(param, analog_sub_buttons[static_cast<std::size_t>(sub_button_id)]);
    }
    deadzone_value = static_cast<int>(param.Get("deadzone", 0.15f) * 100);
    emit mappingChanged();
}

QStringList ConfigureRingController::analogTexts() const {
    QStringList list;
    for (const auto& text : analog_texts) {
        list.append(text);
    }
    return list;
}

void ConfigureRingController::setDeadzone(int value) {
    value = std::clamp(value, 0, 100);
    if (deadzone_value == value) {
        return;
    }
    Common::ParamPackage param = emulated_controller->GetRingParam();
    deadzone_value = value;
    param.Set("deadzone", value / 100.0f);
    emulated_controller->SetRingParam(param);
    emit mappingChanged();
}

void ConfigureRingController::configureAnalog(int sub_button_id) {
    if (sub_button_id < 0 || sub_button_id >= ANALOG_SUB_BUTTONS_NUM || input_setter) {
        return;
    }
    analog_texts[static_cast<std::size_t>(sub_button_id)] = tr("[waiting]");
    emit mappingChanged();
    HandleClick(
        [this, sub_button_id](const Common::ParamPackage& params) {
            Common::ParamPackage param = emulated_controller->GetRingParam();
            SetAnalogParam(params, param,
                           analog_sub_buttons[static_cast<std::size_t>(sub_button_id)]);
            emulated_controller->SetRingParam(param);
        },
        InputCommon::Polling::InputType::Stick);
}

void ConfigureRingController::showAnalogMenu(int sub_button_id, int global_x, int global_y) {
    if (sub_button_id < 0 || sub_button_id >= ANALOG_SUB_BUTTONS_NUM || input_setter) {
        return;
    }
    QMenu context_menu(this);
    Common::ParamPackage param = emulated_controller->GetRingParam();
    context_menu.addAction(tr("Clear"), [&] {
        if (param.Get("engine", "") == "analog_from_button") {
            param.Erase(analog_sub_buttons[static_cast<std::size_t>(sub_button_id)]);
            emulated_controller->SetRingParam(param);
        } else {
            emulated_controller->SetRingParam({});
        }
        UpdateUI();
        analog_texts[static_cast<std::size_t>(sub_button_id)] = tr("[not set]");
        emit mappingChanged();
    });
    context_menu.addAction(tr("Invert axis"), [&] {
        const bool invert_value = param.Get("invert_x", "+") == "-";
        const std::string invert_str = invert_value ? "+" : "-";
        param.Set("invert_x", invert_str);
        emulated_controller->SetRingParam(param);
        UpdateUI();
    });
    QmlMenu::Exec(&context_menu, QPoint{global_x, global_y}, this);
}

void ConfigureRingController::ApplyConfiguration() {
    emulated_controller->DisableConfiguration();
    emulated_controller->SaveCurrentConfig();
    emulated_controller->EnableConfiguration();
}

void ConfigureRingController::LoadConfiguration() {
    UpdateUI();
}

void ConfigureRingController::restoreDefaults() {
    const std::string default_ring_string = InputCommon::GenerateAnalogParamFromKeys(
        0, 0, QtConfig::default_ringcon_analogs[0], QtConfig::default_ringcon_analogs[1], 0, 0.05f);
    emulated_controller->SetRingParam(Common::ParamPackage(default_ring_string));
    UpdateUI();
}

void ConfigureRingController::SetDriverState(const QString& sensor, const QString& button,
                                             bool button_enabled) {
    sensor_text = sensor;
    enable_text = button;
    enable_button_enabled = button_enabled;
    emit driverChanged();
}

void ConfigureRingController::enableRingController() {
    const auto dialog_title = tr("Error enabling ring input");

    is_ring_enabled = false;
    SetDriverState(tr("Not connected"), enable_text, enable_button_enabled);

    if (!Settings::values.enable_joycon_driver) {
        QmlMessageBox::warning(this, dialog_title, tr("Direct Joycon driver is not enabled"));
        return;
    }

    SetDriverState(sensor_text, tr("Configuring"), false);
    View()->repaint();

    const auto result = emulated_controller->SetPollingMode(
        Core::HID::EmulatedDeviceIndex::RightIndex, Common::Input::PollingMode::Ring);
    switch (result) {
    case Common::Input::DriverResult::Success:
        is_ring_enabled = true;
        break;
    case Common::Input::DriverResult::NotSupported:
        QmlMessageBox::warning(this, dialog_title,
                               tr("The current mapped device doesn't support the ring controller"));
        break;
    case Common::Input::DriverResult::NoDeviceDetected:
        QmlMessageBox::warning(this, dialog_title,
                               tr("The current mapped device doesn't have a ring attached"));
        break;
    case Common::Input::DriverResult::InvalidHandle:
        QmlMessageBox::warning(this, dialog_title,
                               tr("The current mapped device is not connected"));
        break;
    default:
        QmlMessageBox::warning(this, dialog_title,
                               tr("Unexpected driver result %1").arg(static_cast<int>(result)));
        break;
    }
    SetDriverState(sensor_text, tr("Enable"), true);
}

void ConfigureRingController::ControllerUpdate(Core::HID::ControllerTriggerType type) {
    if (!is_ring_enabled) {
        return;
    }
    if (type != Core::HID::ControllerTriggerType::RingController) {
        return;
    }

    const auto value = emulated_controller->GetRingSensorValues();
    const auto text = QString::fromStdString(fmt::format("{:.3f}", value.raw_value));
    QMetaObject::invokeMethod(this, [this, text] {
        SetDriverState(text, enable_text, enable_button_enabled);
    });
}

void ConfigureRingController::HandleClick(
    std::function<void(const Common::ParamPackage&)> new_input_setter,
    InputCommon::Polling::InputType type) {
    input_setter = std::move(new_input_setter);

    input_subsystem->BeginMapping(type);

    View()->grabMouse();
    View()->grabKeyboard();
    View()->setFocus();

    timeout_timer->start(2500);
    poll_timer->start(25);
}

void ConfigureRingController::SetPollingResult(const Common::ParamPackage& params, bool abort) {
    timeout_timer->stop();
    poll_timer->stop();
    input_subsystem->StopMapping();

    View()->releaseMouse();
    View()->releaseKeyboard();

    if (!abort && input_setter) {
        (*input_setter)(params);
    }

    UpdateUI();

    input_setter = std::nullopt;
}

bool ConfigureRingController::IsInputAcceptable(const Common::ParamPackage&) const {
    return true;
}

bool ConfigureRingController::eventFilter(QObject* object, QEvent* event) {
    if (object == View() && input_setter) {
        switch (event->type()) {
        case QEvent::KeyPress: {
            auto* key_event = static_cast<QKeyEvent*>(event);
            if (key_event->key() != Qt::Key_Escape) {
                input_subsystem->GetKeyboard()->PressKey(key_event->key());
            }
            return true;
        }
        case QEvent::MouseButtonPress: {
            const auto button =
                GRenderWindow::QtButtonToMouseButton(static_cast<QMouseEvent*>(event)->button());
            input_subsystem->GetMouse()->PressButton(0, 0, button);
            input_subsystem->GetMouse()->NotifyChanged();
            return true;
        }
        case QEvent::MouseButtonRelease:
            return true;
        default:
            break;
        }
    }
    return QmlDialog::eventFilter(object, event);
}

QString ConfigureRingController::ButtonToText(const Common::ParamPackage& param) {
    if (!param.Has("engine")) {
        return QObject::tr("[not set]");
    }

    const QString toggle = QString::fromStdString(param.Get("toggle", false) ? "~" : "");
    const QString inverted = QString::fromStdString(param.Get("inverted", false) ? "!" : "");
    const auto common_button_name = input_subsystem->GetButtonName(param);

    if (param.Get("engine", "") == "keyboard") {
        const QString button_str = GetKeyName(param.Get("code", 0));
        return QObject::tr("%1%2").arg(toggle, button_str);
    }

    if (common_button_name == Common::Input::ButtonNames::Invalid) {
        return QObject::tr("[invalid]");
    }

    if (common_button_name == Common::Input::ButtonNames::Engine) {
        return QString::fromStdString(param.Get("engine", ""));
    }

    if (common_button_name == Common::Input::ButtonNames::Value) {
        if (param.Has("hat")) {
            const QString hat = QString::fromStdString(param.Get("direction", ""));
            return QObject::tr("%1%2Hat %3").arg(toggle, inverted, hat);
        }
        if (param.Has("axis")) {
            const QString axis = QString::fromStdString(param.Get("axis", ""));
            return QObject::tr("%1%2Axis %3").arg(toggle, inverted, axis);
        }
        if (param.Has("axis_x") && param.Has("axis_y") && param.Has("axis_z")) {
            const QString axis_x = QString::fromStdString(param.Get("axis_x", ""));
            const QString axis_y = QString::fromStdString(param.Get("axis_y", ""));
            const QString axis_z = QString::fromStdString(param.Get("axis_z", ""));
            return QObject::tr("%1%2Axis %3,%4,%5").arg(toggle, inverted, axis_x, axis_y, axis_z);
        }
        if (param.Has("motion")) {
            const QString motion = QString::fromStdString(param.Get("motion", ""));
            return QObject::tr("%1%2Motion %3").arg(toggle, inverted, motion);
        }
        if (param.Has("button")) {
            const QString button = QString::fromStdString(param.Get("button", ""));
            return QObject::tr("%1%2Button %3").arg(toggle, inverted, button);
        }
    }

    QString button_name = GetButtonName(common_button_name);
    if (param.Has("hat")) {
        return QObject::tr("%1%2Hat %3").arg(toggle, inverted, button_name);
    }
    if (param.Has("axis")) {
        return QObject::tr("%1%2Axis %3").arg(toggle, inverted, button_name);
    }
    if (param.Has("motion")) {
        return QObject::tr("%1%2Axis %3").arg(toggle, inverted, button_name);
    }
    if (param.Has("button")) {
        return QObject::tr("%1%2Button %3").arg(toggle, inverted, button_name);
    }

    return QObject::tr("[unknown]");
}

QString ConfigureRingController::AnalogToText(const Common::ParamPackage& param,
                                              const std::string& dir) {
    if (!param.Has("engine")) {
        return QObject::tr("[not set]");
    }

    if (param.Get("engine", "") == "analog_from_button") {
        return ButtonToText(Common::ParamPackage{param.Get(dir, "")});
    }

    if (!param.Has("axis_x") || !param.Has("axis_y")) {
        return QObject::tr("[unknown]");
    }

    const auto engine_str = param.Get("engine", "");
    const QString axis_x_str = QString::fromStdString(param.Get("axis_x", ""));
    const QString axis_y_str = QString::fromStdString(param.Get("axis_y", ""));
    const bool invert_x = param.Get("invert_x", "+") == "-";
    const bool invert_y = param.Get("invert_y", "+") == "-";

    if (dir == "modifier") {
        return QObject::tr("[unused]");
    }

    if (dir == "left") {
        const QString invert_x_str = QString::fromStdString(invert_x ? "+" : "-");
        return QObject::tr("Axis %1%2").arg(axis_x_str, invert_x_str);
    }
    if (dir == "right") {
        const QString invert_x_str = QString::fromStdString(invert_x ? "-" : "+");
        return QObject::tr("Axis %1%2").arg(axis_x_str, invert_x_str);
    }
    if (dir == "up") {
        const QString invert_y_str = QString::fromStdString(invert_y ? "-" : "+");
        return QObject::tr("Axis %1%2").arg(axis_y_str, invert_y_str);
    }
    if (dir == "down") {
        const QString invert_y_str = QString::fromStdString(invert_y ? "+" : "-");
        return QObject::tr("Axis %1%2").arg(axis_y_str, invert_y_str);
    }

    return QObject::tr("[unknown]");
}
