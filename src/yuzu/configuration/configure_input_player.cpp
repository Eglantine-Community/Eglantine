// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2016 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "yuzu/configuration/configure_input_player.h"

#include <algorithm>
#include <cmath>
#include <memory>
#include <utility>

#include <QCheckBox>
#include <QColor>
#include <QCoreApplication>
#include <QDialog>
#include <QGuiApplication>
#include <QInputDialog>
#include <QKeyEvent>
#include <QMenu>
#include <QMessageBox>
#include <QMouseEvent>
#include <QPushButton>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWidget>
#include <QTimer>
#include <QUrl>
#include <QVariant>
#include <QWheelEvent>

#include "common/assert.h"
#include "common/param_package.h"
#include "hid_core/frontend/emulated_controller.h"
#include "hid_core/hid_core.h"
#include "hid_core/hid_types.h"
#include "input_common/drivers/keyboard.h"
#include "input_common/drivers/mouse.h"
#include "input_common/main.h"
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
#include "input_common/drivers/switch2_native.h"
#include "sw2_input_bridge.h"
#endif
#include "qt_common/config/qt_config.h"
#include "qt_common/config/uisettings.h"
#include "yuzu/bootmanager.h"
#include "yuzu/configuration/configure_input_player_widget.h"
#include "yuzu/configuration/configure_mouse_panning.h"
#include "yuzu/configuration/input_profiles.h"
#include "yuzu/util/limitable_input_dialog.h"
const std::array<std::string, ConfigureInputPlayer::ANALOG_SUB_BUTTONS_NUM>
    ConfigureInputPlayer::analog_sub_buttons{{
        "up",
        "down",
        "left",
        "right",
    }};

namespace {

bool ShouldGrabMouse() {
    return !QGuiApplication::platformName().startsWith(QStringLiteral("wayland"),
                                                       Qt::CaseInsensitive);
}

QString NativeButtonLabel(int index) {
    namespace NativeButton = Settings::NativeButton;
    switch (index) {
    case NativeButton::A:
        return QObject::tr("A");
    case NativeButton::B:
        return QObject::tr("B");
    case NativeButton::X:
        return QObject::tr("X");
    case NativeButton::Y:
        return QObject::tr("Y");
    case NativeButton::LStick:
        return QObject::tr("L Stick Press");
    case NativeButton::RStick:
        return QObject::tr("R Stick Press");
    case NativeButton::L:
        return QObject::tr("L");
    case NativeButton::R:
        return QObject::tr("R");
    case NativeButton::ZL:
        return QObject::tr("ZL");
    case NativeButton::ZR:
        return QObject::tr("ZR");
    case NativeButton::Plus:
        return QObject::tr("Plus");
    case NativeButton::Minus:
        return QObject::tr("Minus");
    case NativeButton::DLeft:
        return QObject::tr("D-Pad Left");
    case NativeButton::DUp:
        return QObject::tr("D-Pad Up");
    case NativeButton::DRight:
        return QObject::tr("D-Pad Right");
    case NativeButton::DDown:
        return QObject::tr("D-Pad Down");
    case NativeButton::SLLeft:
        return QObject::tr("SL Left");
    case NativeButton::SRLeft:
        return QObject::tr("SR Left");
    case NativeButton::Home:
        return QObject::tr("Home");
    case NativeButton::Screenshot:
        return QObject::tr("Capture");
    case NativeButton::SLRight:
        return QObject::tr("SL Right");
    case NativeButton::SRRight:
        return QObject::tr("SR Right");
    default:
        return QObject::tr("Button %1").arg(index + 1);
    }
}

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
    case Common::Input::ButtonNames::TriggerZR:
        return QObject::tr("ZR");
    case Common::Input::ButtonNames::TriggerZL:
        return QObject::tr("ZL");
    case Common::Input::ButtonNames::TriggerSR:
        return QObject::tr("SR");
    case Common::Input::ButtonNames::TriggerSL:
        return QObject::tr("SL");
    case Common::Input::ButtonNames::ButtonStickL:
        return QObject::tr("Stick L");
    case Common::Input::ButtonNames::ButtonStickR:
        return QObject::tr("Stick R");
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
    case Common::Input::ButtonNames::ButtonPlus:
        return QObject::tr("Plus");
    case Common::Input::ButtonNames::ButtonMinus:
        return QObject::tr("Minus");
    case Common::Input::ButtonNames::ButtonHome:
        return QObject::tr("Home");
    case Common::Input::ButtonNames::ButtonCapture:
        return QObject::tr("Capture");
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
    case Common::Input::ButtonNames::Home:
        return QObject::tr("Home");
    case Common::Input::ButtonNames::Touch:
        return QObject::tr("Touch");
    case Common::Input::ButtonNames::ButtonMouseWheel:
        return QObject::tr("Wheel", "Indicates the mouse wheel");
    case Common::Input::ButtonNames::ButtonBackward:
        return QObject::tr("Backward");
    case Common::Input::ButtonNames::ButtonForward:
        return QObject::tr("Forward");
    case Common::Input::ButtonNames::ButtonTask:
        return QObject::tr("Task");
    case Common::Input::ButtonNames::ButtonExtra:
        return QObject::tr("Extra");
    default:
        return QObject::tr("[undefined]");
    }
}

QString GetDirectionName(const std::string& direction) {
    if (direction == "left") {
        return QObject::tr("Left");
    }
    if (direction == "right") {
        return QObject::tr("Right");
    }
    if (direction == "up") {
        return QObject::tr("Up");
    }
    if (direction == "down") {
        return QObject::tr("Down");
    }
    UNIMPLEMENTED_MSG("Unimplemented direction name={}", direction);
    return QString::fromStdString(direction);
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

QString ConfigureInputPlayer::ButtonToText(const Common::ParamPackage& param) const {
    if (!param.Has("engine")) {
        return QObject::tr("[not set]");
    }

    const QString toggle = QString::fromStdString(param.Get("toggle", false) ? "~" : "");
    const QString inverted = QString::fromStdString(param.Get("inverted", false) ? "!" : "");
    const QString invert = QString::fromStdString(param.Get("invert", "+") == "-" ? "-" : "");
    const QString turbo = QString::fromStdString(param.Get("turbo", false) ? "$" : "");
    const auto common_button_name = input_subsystem->GetButtonName(param);

    if (param.Get("engine", "") == "keyboard") {
        const QString button_str = GetKeyName(param.Get("code", 0));
        return QObject::tr("%1%2%3%4").arg(turbo, toggle, inverted, button_str);
    }

    if (common_button_name == Common::Input::ButtonNames::Invalid) {
        return QObject::tr("[invalid]");
    }

    if (common_button_name == Common::Input::ButtonNames::Engine) {
        return QString::fromStdString(param.Get("engine", ""));
    }

    if (common_button_name == Common::Input::ButtonNames::Value) {
        if (param.Has("hat")) {
            const QString hat = GetDirectionName(param.Get("direction", ""));
            return QObject::tr("%1%2%3Hat %4").arg(turbo, toggle, inverted, hat);
        }
        if (param.Has("axis")) {
            const QString axis = QString::fromStdString(param.Get("axis", ""));
            return QObject::tr("%1%2%3Axis %4").arg(toggle, inverted, invert, axis);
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
            return QObject::tr("%1%2%3Button %4").arg(turbo, toggle, inverted, button);
        }
    }

    QString button_name = GetButtonName(common_button_name);
    if (param.Has("hat")) {
        return QObject::tr("%1%2%3Hat %4").arg(turbo, toggle, inverted, button_name);
    }
    if (param.Has("axis")) {
        return QObject::tr("%1%2%3Axis %4").arg(toggle, inverted, invert, button_name);
    }
    if (param.Has("motion")) {
        return QObject::tr("%1%2Axis %3").arg(toggle, inverted, button_name);
    }
    if (param.Has("button")) {
        return QObject::tr("%1%2%3Button %4").arg(turbo, toggle, inverted, button_name);
    }

    return QObject::tr("[unknown]");
}

QString ConfigureInputPlayer::AnalogToText(const Common::ParamPackage& param,
                                           const std::string& dir) const {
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

namespace {

QString ControllerTypeName(Core::HID::NpadStyleIndex type) {
    switch (type) {
    case Core::HID::NpadStyleIndex::Fullkey:
        return ConfigureInputPlayer::tr("Pro Controller");
    case Core::HID::NpadStyleIndex::JoyconDual:
        return ConfigureInputPlayer::tr("Dual Joycons");
    case Core::HID::NpadStyleIndex::JoyconLeft:
        return ConfigureInputPlayer::tr("Left Joycon");
    case Core::HID::NpadStyleIndex::JoyconRight:
        return ConfigureInputPlayer::tr("Right Joycon");
    case Core::HID::NpadStyleIndex::Handheld:
        return ConfigureInputPlayer::tr("Handheld");
    case Core::HID::NpadStyleIndex::GameCube:
        return ConfigureInputPlayer::tr("GameCube Controller");
    case Core::HID::NpadStyleIndex::Pokeball:
        return ConfigureInputPlayer::tr("Poke Ball Plus");
    case Core::HID::NpadStyleIndex::NES:
        return ConfigureInputPlayer::tr("NES Controller");
    case Core::HID::NpadStyleIndex::SNES:
        return ConfigureInputPlayer::tr("SNES Controller");
    case Core::HID::NpadStyleIndex::N64:
        return ConfigureInputPlayer::tr("N64 Controller");
    case Core::HID::NpadStyleIndex::SegaGenesis:
        return ConfigureInputPlayer::tr("Sega Genesis");
    default:
        return {};
    }
}

QVariantList BuildOptionList(const std::vector<QString>& names) {
    QVariantList list;
    list.reserve(static_cast<qsizetype>(names.size()));
    for (const QString& name : names) {
        QVariantMap item;
        item.insert(QStringLiteral("text"), name);
        list.push_back(item);
    }
    return list;
}

}

ConfigureInputPlayer::ConfigureInputPlayer(QWidget* parent, std::size_t player_index_,
                                           QWidget* bottom_row_,
                                           InputCommon::InputSubsystem* input_subsystem_,
                                           InputProfiles* profiles_, Core::HID::HIDCore& hid_core_,
                                           bool is_powered_on_, bool debug_)
    : QmlTab(nullptr, parent), console_input_{bottom_row_}, player_index{player_index_},
      debug{debug_}, is_powered_on{is_powered_on_}, input_subsystem{input_subsystem_},
      profiles{profiles_}, timeout_timer{std::make_unique<QTimer>()},
      poll_timer{std::make_unique<QTimer>()}, emulated_controller{nullptr}, hid_core{hid_core_} {
    if (player_index == 0) {
        auto* emulated_controller_p1 =
            hid_core.GetEmulatedController(Core::HID::NpadIdType::Player1);
        auto* emulated_controller_handheld =
            hid_core.GetEmulatedController(Core::HID::NpadIdType::Handheld);
        emulated_controller_p1->SaveCurrentConfig();
        emulated_controller_p1->EnableConfiguration();
        emulated_controller_handheld->SaveCurrentConfig();
        emulated_controller_handheld->EnableConfiguration();
        if (emulated_controller_handheld->IsConnected(true)) {
            emulated_controller_p1->Disconnect();
            emulated_controller = emulated_controller_handheld;
        } else {
            emulated_controller = emulated_controller_p1;
        }
    } else {
        emulated_controller = hid_core.GetEmulatedControllerByIndex(player_index);
        emulated_controller->SaveCurrentConfig();
        emulated_controller->EnableConfiguration();
    }

    setAccessibleName(playerName());
    setFocusPolicy(Qt::ClickFocus);

    enable_all_controllers_ = Settings::values.enable_all_controllers.GetValue();
    if (debug || player_index == 9) {
        index_controller_type_pairs = {{0, Core::HID::NpadStyleIndex::Fullkey}};
    } else {
        SetConnectableControllers();
    }

    timeout_timer->setSingleShot(true);
    connect(timeout_timer.get(), &QTimer::timeout, this, [this] { SetPollingResult({}, true); });

    connect(poll_timer.get(), &QTimer::timeout, this, [this] {
        const auto& params = input_subsystem->GetNextInput();
        if (params.Has("engine") && IsInputAcceptable(params)) {
            SetPollingResult(params, false);
        }
    });

    LoadConfiguration();

    preview_ = new PlayerControlPreview(this);
    preview_->hide();
    connect(preview_, &PlayerControlPreview::frameUpdated, this, [this] {
        ++preview_revision_;
        emit previewChanged();
    });
    preview_->SetController(emulated_controller);

    if (View() != nullptr && View()->engine() != nullptr) {
        View()->engine()->addImageProvider(QStringLiteral("controllerPreview"),
                                           new PlayerPreviewImageProvider(preview_));
    }

    Expose(QStringLiteral("page"), this);
    LoadQml(QUrl(QStringLiteral("qrc:/qml/ConfigureInputPlayer.qml")));

    if (View() != nullptr) {
        View()->installEventFilter(this);
    }
}

ConfigureInputPlayer::~ConfigureInputPlayer() {
    finishSetupPreview(false);
    if (player_index == 0) {
        auto* emulated_controller_p1 =
            hid_core.GetEmulatedController(Core::HID::NpadIdType::Player1);
        auto* emulated_controller_handheld =
            hid_core.GetEmulatedController(Core::HID::NpadIdType::Handheld);
        emulated_controller_p1->DisableConfiguration();
        emulated_controller_handheld->DisableConfiguration();
    } else {
        emulated_controller->DisableConfiguration();
    }
}

QString ConfigureInputPlayer::playerName() const {
    if (debug || player_index == 9) {
        return tr("Controller");
    }
    return tr("Player %1").arg(player_index + 1);
}


bool ConfigureInputPlayer::Sw2Available() const {
    return console_input_ != nullptr && console_input_->property("sw2Available").toBool();
}

Core::HID::NpadStyleIndex ConfigureInputPlayer::ModelTypeForId(const QString& id) const {
    using Core::HID::NpadStyleIndex;
    if (id == QStringLiteral("pro2") || id == QStringLiteral("pro")) {
        return NpadStyleIndex::Fullkey;
    }
    if (id == QStringLiteral("jc2pair") || id == QStringLiteral("jc_dual")) {
        return NpadStyleIndex::JoyconDual;
    }
    if (id == QStringLiteral("jc2l") || id == QStringLiteral("jc_left")) {
        return NpadStyleIndex::JoyconLeft;
    }
    if (id == QStringLiteral("jc2r") || id == QStringLiteral("jc_right")) {
        return NpadStyleIndex::JoyconRight;
    }
    if (id == QStringLiteral("nso_gc") || id == QStringLiteral("gc")) {
        return NpadStyleIndex::GameCube;
    }
    if (id == QStringLiteral("handheld")) {
        return NpadStyleIndex::Handheld;
    }
    if (id == QStringLiteral("pokeball")) {
        return NpadStyleIndex::Pokeball;
    }
    if (id == QStringLiteral("nes")) {
        return NpadStyleIndex::NES;
    }
    if (id == QStringLiteral("snes")) {
        return NpadStyleIndex::SNES;
    }
    if (id == QStringLiteral("n64")) {
        return NpadStyleIndex::N64;
    }
    if (id == QStringLiteral("genesis")) {
        return NpadStyleIndex::SegaGenesis;
    }
    return NpadStyleIndex::Fullkey;
}

QString ConfigureInputPlayer::ModelIdForType(Core::HID::NpadStyleIndex type) const {
    using Core::HID::NpadStyleIndex;
    switch (type) {
    case NpadStyleIndex::Fullkey:
        return QStringLiteral("pro");
    case NpadStyleIndex::JoyconDual:
        return QStringLiteral("jc_dual");
    case NpadStyleIndex::JoyconLeft:
        return QStringLiteral("jc_left");
    case NpadStyleIndex::JoyconRight:
        return QStringLiteral("jc_right");
    case NpadStyleIndex::GameCube:
        return QStringLiteral("gc");
    case NpadStyleIndex::Handheld:
        return QStringLiteral("handheld");
    case NpadStyleIndex::Pokeball:
        return QStringLiteral("pokeball");
    case NpadStyleIndex::NES:
        return QStringLiteral("nes");
    case NpadStyleIndex::SNES:
        return QStringLiteral("snes");
    case NpadStyleIndex::N64:
        return QStringLiteral("n64");
    case NpadStyleIndex::SegaGenesis:
        return QStringLiteral("genesis");
    default:
        return QStringLiteral("pro");
    }
}

QString ConfigureInputPlayer::InferModelId() const {
    const Core::HID::NpadStyleIndex type = CurrentControllerType();
    QString id = ModelIdForType(type);
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    if (Sw2Available() && emulated_controller != nullptr) {
        const auto mapped = emulated_controller->GetMappedDevices();
        for (const auto& device : mapped) {
            if (device.Get("engine", "") != "switch2_native") {
                continue;
            }
            const int pad = device.Get("pad", 0);
            QString candidate;
            switch (pad) {
            case 3:
                candidate = QStringLiteral("pro2");
                break;
            case 6:
                candidate = QStringLiteral("jc2pair");
                break;
            case 1:
                candidate = QStringLiteral("jc2l");
                break;
            case 2:
                candidate = QStringLiteral("jc2r");
                break;
            case 4:
                candidate = QStringLiteral("nso_gc");
                break;
            default:
                break;
            }
            if (!candidate.isEmpty() && ModelTypeForId(candidate) == type) {
                id = candidate;
                break;
            }
        }
    }
#endif
    return id;
}

void ConfigureInputPlayer::SyncModelFromType() {
    const Core::HID::NpadStyleIndex type = CurrentControllerType();
    if (model_id_.isEmpty() || ModelTypeForId(model_id_) != type) {
        model_id_ = ModelIdForType(type);
    }
    if (model_id_ == QStringLiteral("pro") && Sw2Available()) {
        const QString inferred = InferModelId();
        if (!inferred.isEmpty()) {
            model_id_ = inferred;
        }
    }
    if (!enable_all_controllers_) {
        const auto type_id = ModelIdForType(type);
        if (type_id == QStringLiteral("pokeball") || type_id == QStringLiteral("nes") ||
            type_id == QStringLiteral("snes") || type_id == QStringLiteral("n64") ||
            type_id == QStringLiteral("genesis")) {
            model_id_ = QStringLiteral("pro");
        }
    }
}

QVariantList ConfigureInputPlayer::models() const {
    QVariantList list;
    if (debug || player_index == 9) {
        QVariantMap item;
        item.insert(QStringLiteral("id"), QStringLiteral("pro"));
        item.insert(QStringLiteral("text"), tr("Pro Controller"));
        item.insert(QStringLiteral("typeIndex"), 0);
        item.insert(QStringLiteral("family"), QStringLiteral("switch1"));
        item.insert(QStringLiteral("legacy"), false);
        list.push_back(item);
        return list;
    }

    const auto add_model = [this, &list](const char* id, const QString& text, const QString& family,
                                         const QString& note,
                                         Core::HID::NpadStyleIndex type) {
        const int type_index = GetIndexFromControllerType(type);
        if (type_index < 0) {
            return;
        }
        QVariantMap item;
        item.insert(QStringLiteral("id"), QString::fromLatin1(id));
        item.insert(QStringLiteral("text"), text);
        item.insert(QStringLiteral("typeIndex"), type_index);
        item.insert(QStringLiteral("family"), family);
        item.insert(QStringLiteral("note"), note);
        item.insert(QStringLiteral("legacy"), family == QStringLiteral("legacy"));
        item.insert(QStringLiteral("player1Only"), QString::fromLatin1(id) == QStringLiteral("handheld"));
        list.push_back(item);
    };

    using Core::HID::NpadStyleIndex;
    if (Sw2Available()) {
        add_model("pro2", tr("Pro Controller 2"), QStringLiteral("switch2"),
                  tr("Switch 2 · Bluetooth / USB-C"), NpadStyleIndex::Fullkey);
        add_model("jc2pair", tr("Joy-Con 2 (Pair)"), QStringLiteral("switch2"),
                  tr("Switch 2 · grip or attached"), NpadStyleIndex::JoyconDual);
        add_model("jc2l", tr("Joy-Con 2 (L)"), QStringLiteral("switch2"),
                  tr("Switch 2 · sideways left"), NpadStyleIndex::JoyconLeft);
        add_model("jc2r", tr("Joy-Con 2 (R)"), QStringLiteral("switch2"),
                  tr("Switch 2 · sideways right"), NpadStyleIndex::JoyconRight);
        add_model("nso_gc", tr("NSO GameCube Controller"), QStringLiteral("switch2"),
                  tr("Switch 2 · USB adapter"), NpadStyleIndex::GameCube);
    }
    add_model("pro", tr("Pro Controller"), QStringLiteral("switch1"),
              tr("Switch 1 · Bluetooth / USB-C"), NpadStyleIndex::Fullkey);
    add_model("jc_dual", tr("Dual Joycons"), QStringLiteral("switch1"),
              tr("Switch 1 · grip or held"), NpadStyleIndex::JoyconDual);
    add_model("jc_left", tr("Left Joycon"), QStringLiteral("switch1"),
              tr("Switch 1 · sideways left"), NpadStyleIndex::JoyconLeft);
    add_model("jc_right", tr("Right Joycon"), QStringLiteral("switch1"),
              tr("Switch 1 · sideways right"), NpadStyleIndex::JoyconRight);
    add_model("gc", tr("GameCube Controller"), QStringLiteral("switch1"),
              tr("Switch 1 · adapter or WaveBird"), NpadStyleIndex::GameCube);
    if (player_index == 0) {
        add_model("handheld", tr("Handheld"), QStringLiteral("handheld"),
                  tr("Player 1 · console built-in controls"), NpadStyleIndex::Handheld);
    }
    if (enable_all_controllers_) {
        add_model("pokeball", tr("Poke Ball Plus"), QStringLiteral("legacy"),
                  tr("Legacy · for simple games"), NpadStyleIndex::Pokeball);
        add_model("nes", tr("NES Controller"), QStringLiteral("legacy"),
                  tr("Legacy · NES layout"), NpadStyleIndex::NES);
        add_model("snes", tr("SNES Controller"), QStringLiteral("legacy"),
                  tr("Legacy · SNES layout"), NpadStyleIndex::SNES);
        add_model("n64", tr("N64 Controller"), QStringLiteral("legacy"),
                  tr("Legacy · N64 layout"), NpadStyleIndex::N64);
        add_model("genesis", tr("Sega Genesis"), QStringLiteral("legacy"),
                  tr("Legacy · Genesis layout"), NpadStyleIndex::SegaGenesis);
    }
    return list;
}

int ConfigureInputPlayer::modelIndex() const {
    const auto list = models();
    for (int i = 0; i < list.size(); ++i) {
        if (list[i].toMap().value(QStringLiteral("id")).toString() == model_id_) {
            return i;
        }
    }
    return -1;
}

void ConfigureInputPlayer::setModel(int index) {
    const auto list = models();
    if (index < 0 || index >= list.size()) {
        return;
    }
    const QVariantMap item = list[index].toMap();
    const QString id = item.value(QStringLiteral("id")).toString();
    const int type_index = item.value(QStringLiteral("typeIndex")).toInt();
    model_id_ = id;
    if (type_index != controller_type_index_) {
        setControllerType(type_index);
    } else {
        emit selectionChanged();
    }
    emit layoutChanged();
}

QVariantMap ConfigureInputPlayer::liveState() const {
    if (preview_ == nullptr) {
        return {};
    }
    return preview_->GetLiveState();
}

QString ConfigureInputPlayer::connectionMeta() const {
    if (device_index_ < 0 || static_cast<std::size_t>(device_index_) >= input_devices.size()) {
        return tr("No device");
    }
    const auto& device = input_devices[static_cast<std::size_t>(device_index_)];
    const std::string engine = device.Get("engine", "");
    if (engine.empty() || engine == "any") {
        return tr("Any input");
    }
    if (engine == "keyboard") {
        return tr("Keyboard only");
    }
    if (engine == "mouse") {
        return tr("Mouse only");
    }
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    if (engine == "switch2_native") {
        const int port = device.Get("port", 0);
        const int pad = device.Get("pad", 0);
        for (const auto& info : InputCommon::GetSwitch2DeviceInfos()) {
            if (static_cast<int>(info.port) != port) {
                continue;
            }
            const int kind = static_cast<int>(info.kind);
            if (pad != 0 && kind != pad && !(pad == 6 && (kind == 1 || kind == 2))) {
                continue;
            }
            const QString transport = (info.transport == SW2_TRANSPORT_USB)              ? tr("USB")
                                      : (info.transport == SW2_TRANSPORT_BLE_WINUSB_HCI) ? tr("USB adapter")
                                                                                         : tr("Bluetooth");
            return QStringLiteral("%1 · %2%").arg(transport).arg(info.battery_percent);
        }
    }
#endif
    if (engine == "sdl" || engine == "gcadapter") {
        return tr("Gamepad");
    }
    if (engine == "joycon") {
        return tr("Native driver");
    }
    return tr("Connected");
}

QVariantList ConfigureInputPlayer::controllerTypes() const {
    std::vector<QString> names;
    names.reserve(index_controller_type_pairs.size());
    for (const auto& [index, type] : index_controller_type_pairs) {
        names.push_back(ControllerTypeName(type));
    }
    return BuildOptionList(names);
}

QVariantList ConfigureInputPlayer::devices() const {
    QVariantList list;
    list.reserve(static_cast<qsizetype>(input_devices.size()));
    for (const auto& device : input_devices) {
        QVariantMap item;
        const std::string engine = device.Get("engine", "");
        const std::string display = device.Get("display", "Unknown");
        QString label = QString::fromStdString(display);
        if (engine.empty() || engine == "any") {
            label = tr("None (keep mappings)");
        } else if (engine == "keyboard") {
            label = tr("Keyboard Only");
        } else if (engine == "mouse") {
            label = tr("Mouse Only");
        }
        item.insert(QStringLiteral("text"), label);
        item.insert(QStringLiteral("display"), QString::fromStdString(display));
        item.insert(QStringLiteral("engine"), QString::fromStdString(engine));
        item.insert(QStringLiteral("port"), device.Get("port", 0));
        item.insert(QStringLiteral("pad"), device.Get("pad", 0));
        QStringList identity;
        for (const auto* key : {"engine", "guid", "guid2", "port", "pad", "display"}) {
            identity.push_back(QString::fromStdString(device.Get(key, "")));
        }
        item.insert(QStringLiteral("key"), identity.join(QChar{0x1f}));
        QString group = QStringLiteral("Controllers");
        QString kind;
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
        if (engine == "switch2_native") {
            group = QStringLiteral("Switch 2");
            switch (device.Get("pad", 0)) {
            case 3:
                kind = QStringLiteral("pro2");
                break;
            case 1:
                kind = QStringLiteral("jc2l");
                break;
            case 2:
                kind = QStringLiteral("jc2r");
                break;
            case 6:
                kind = QStringLiteral("jc2pair");
                break;
            case 4:
                kind = QStringLiteral("nso_gc");
                break;
            default:
                break;
            }
        }
#endif
        if (engine == "sdl" || engine == "gcadapter" || engine == "joycon") {
            group = QStringLiteral("USB / Bluetooth gamepads");
        } else if (engine == "keyboard" || engine == "mouse") {
            group = QStringLiteral("Controllers");
        }
        item.insert(QStringLiteral("group"), group);
        item.insert(QStringLiteral("kind"), kind);
        list.push_back(item);
    }
    return list;
}

QString ConfigureInputPlayer::ResolveProfileName(int index) const {
    const auto options = profileOptions();
    if (index < 0 || index >= options.size()) {
        return QStringLiteral("Default");
    }
    return options[index].toMap().value(QStringLiteral("text")).toString();
}

QVariantList ConfigureInputPlayer::profileOptions() const {
    QVariantList list;
    list.push_back(QVariantMap{{QStringLiteral("text"), QStringLiteral("Default")}});
    if (profiles != nullptr) {
        for (const auto& name : profiles->GetInputProfileNames()) {
            if (name == "Default") {
                continue;
            }
            list.push_back(QVariantMap{{QStringLiteral("text"), QString::fromStdString(name)}});
        }
    }
    return list;
}

void ConfigureInputPlayer::ApplyConfiguration() {
    finishSetupPreview(false);
    if (player_index < Settings::values.players.GetValue().size()) {
        Settings::values.players.GetValue()[player_index].vibration_enabled = vibration_enabled_;
    }
    if (player_index == 0) {
        auto* emulated_controller_p1 =
            hid_core.GetEmulatedController(Core::HID::NpadIdType::Player1);
        auto* emulated_controller_handheld =
            hid_core.GetEmulatedController(Core::HID::NpadIdType::Handheld);
        emulated_controller_p1->DisableConfiguration();
        emulated_controller_p1->SaveCurrentConfig();
        emulated_controller_p1->EnableConfiguration();
        emulated_controller_handheld->DisableConfiguration();
        emulated_controller_handheld->SaveCurrentConfig();
        emulated_controller_handheld->EnableConfiguration();
        return;
    }
    emulated_controller->DisableConfiguration();
    emulated_controller->SaveCurrentConfig();
    emulated_controller->EnableConfiguration();
}

void ConfigureInputPlayer::changeEvent(QEvent* event) {
    if (event->type() == QEvent::LanguageChange) {
        RetranslateUI();
    }
    QmlTab::changeEvent(event);
}

void ConfigureInputPlayer::RetranslateUI() {
    emit playerNameChanged();
    UpdateUI();
    emit selectionChanged();
}

void ConfigureInputPlayer::LoadConfiguration() {
    emulated_controller->ReloadFromSettings();

    UpdateUI();
    UpdateInputDeviceCombobox();
    UpdateLayoutFlags();

    controller_type_index_ = GetIndexFromControllerType(emulated_controller->GetNpadStyleIndex(true));
    if (controller_type_index_ < 0) {
        controller_type_index_ = 0;
    }
    connected_ = emulated_controller->IsConnected(true);
    SyncModelFromType();
    ReloadPlayerSettings();
    UpdateLayoutFlags();
    UpdateInputProfiles();

    emit selectionChanged();
    emit connectedChanged();
}

void ConfigureInputPlayer::setConnected(bool connected) {
    if (connected_ == connected) {
        return;
    }
    connected_ = connected;
    if (connected_) {
        emulated_controller->Connect(true);
    } else {
        emulated_controller->Disconnect();
    }
    emit connectedChanged();
    emit Connected(connected_);
}

void ConfigureInputPlayer::ConnectPlayer(bool connected) {
    setConnected(connected);
}

void ConfigureInputPlayer::setVibrationEnabled(bool enabled) {
    if (vibration_enabled_ == enabled) {
        return;
    }
    vibration_enabled_ = enabled;
    emit playerSettingsChanged();
}

void ConfigureInputPlayer::ReloadPlayerSettings() {
    if (player_index >= Settings::values.players.GetValue().size()) {
        return;
    }
    const bool enabled = Settings::values.players.GetValue()[player_index].vibration_enabled;
    if (vibration_enabled_ != enabled) {
        vibration_enabled_ = enabled;
        emit playerSettingsChanged();
    }
}

void ConfigureInputPlayer::setControllerType(int index) {
    if (index == controller_type_index_ || index < 0
        || static_cast<size_t>(index) >= index_controller_type_pairs.size()) {
        return;
    }
    controller_type_index_ = index;
    const Core::HID::NpadStyleIndex type = GetControllerTypeFromIndex(index);

    UpdateLayoutFlags();

    if (player_index == 0) {
        auto* emulated_controller_p1 =
            hid_core.GetEmulatedController(Core::HID::NpadIdType::Player1);
        auto* emulated_controller_handheld =
            hid_core.GetEmulatedController(Core::HID::NpadIdType::Handheld);
        const bool is_connected = emulated_controller->IsConnected(true);

        emulated_controller_p1->SetNpadStyleIndex(type);
        emulated_controller_handheld->SetNpadStyleIndex(type);
        if (is_connected) {
            if (type == Core::HID::NpadStyleIndex::Handheld) {
                emulated_controller_p1->Disconnect();
                emulated_controller_handheld->Connect(true);
                emulated_controller = emulated_controller_handheld;
            } else {
                emulated_controller_handheld->Disconnect();
                emulated_controller_p1->Connect(true);
                emulated_controller = emulated_controller_p1;
            }
        }
        if (preview_ != nullptr) {
            preview_->SetController(emulated_controller);
        }
        emit HandheldStateChanged(type == Core::HID::NpadStyleIndex::Handheld);
    }

    emulated_controller->SetNpadStyleIndex(type);
    SyncModelFromType();
    emit selectionChanged();
    emit bindingsChanged();
}

void ConfigureInputPlayer::activateDevice(int index) {
    if (index < 0 || static_cast<size_t>(index) >= input_devices.size()) {
        return;
    }
    device_index_ = index;
#ifdef ENABLE_SW2_NATIVE_CONTROLLERS
    if (!debug && input_devices[static_cast<std::size_t>(index)].Get("engine", "") ==
                      "switch2_native") {
        QString id;
        switch (input_devices[static_cast<std::size_t>(index)].Get("pad", 0)) {
        case 3:
            id = QStringLiteral("pro2");
            break;
        case 6:
            id = QStringLiteral("jc2pair");
            break;
        case 1:
            id = QStringLiteral("jc2l");
            break;
        case 2:
            id = QStringLiteral("jc2r");
            break;
        case 4:
            id = QStringLiteral("nso_gc");
            break;
        default:
            break;
        }
        const auto list = models();
        for (int i = 0; i < list.size(); ++i) {
            if (list[i].toMap().value(QStringLiteral("id")).toString() == id) {
                setModel(i);
                break;
            }
        }
    }
#endif
    emit selectionChanged();
    UpdateMappingWithDefaults();
}

void ConfigureInputPlayer::refreshDevices() {
    emit RefreshInputDevices();
}

void ConfigureInputPlayer::UpdateInputDevices() {
    input_devices = input_subsystem->GetInputDevices();
    emit selectionChanged();
}

void ConfigureInputPlayer::UpdateInputDeviceCombobox() {
    if (device_index_ == 0) {
        UpdateInputDevices();
        return;
    }

    const auto mapped_devices = emulated_controller->GetMappedDevices();
    UpdateInputDevices();

    if (mapped_devices.empty()) {
        return;
    }

    if (mapped_devices.size() > 2) {
        device_index_ = 0;
        emit selectionChanged();
        return;
    }

    const auto first_engine = mapped_devices[0].Get("engine", "");
    const auto first_guid = mapped_devices[0].Get("guid", "");
    const auto first_port = mapped_devices[0].Get("port", 0);
    const auto first_pad = mapped_devices[0].Get("pad", 0);

    if (mapped_devices.size() == 1) {
        const auto devices_it = std::find_if(
            input_devices.begin(), input_devices.end(),
            [first_engine, first_guid, first_port, first_pad](const Common::ParamPackage& param) {
                return param.Get("engine", "") == first_engine &&
                       param.Get("guid", "") == first_guid && param.Get("port", 0) == first_port &&
                       param.Get("pad", 0) == first_pad;
            });
        device_index_ = devices_it != input_devices.end()
                            ? static_cast<int>(std::distance(input_devices.begin(), devices_it))
                            : 0;
        emit selectionChanged();
        return;
    }

    const auto second_engine = mapped_devices[1].Get("engine", "");
    const auto second_guid = mapped_devices[1].Get("guid", "");
    const auto second_port = mapped_devices[1].Get("port", 0);

    const bool is_keyboard_mouse = (first_engine == "keyboard" || first_engine == "mouse") &&
                                   (second_engine == "keyboard" || second_engine == "mouse");

    if (is_keyboard_mouse) {
        device_index_ = 2;
        emit selectionChanged();
        return;
    }

    const bool is_engine_equal = first_engine == second_engine;
    const bool is_port_equal = first_port == second_port;

    if (is_engine_equal && is_port_equal) {
        const auto devices_it = std::find_if(
            input_devices.begin(), input_devices.end(),
            [first_engine, first_guid, second_guid, first_port](const Common::ParamPackage& param) {
                const bool is_guid_valid =
                    (param.Get("guid", "") == first_guid &&
                     param.Get("guid2", "") == second_guid) ||
                    (param.Get("guid", "") == second_guid &&
                     param.Get("guid2", "") == first_guid);
                return param.Get("engine", "") == first_engine && is_guid_valid &&
                       param.Get("port", 0) == first_port;
            });
        device_index_ = devices_it != input_devices.end()
                            ? static_cast<int>(std::distance(input_devices.begin(), devices_it))
                            : 0;
    } else {
        device_index_ = 0;
    }
    emit selectionChanged();
}

void ConfigureInputPlayer::UpdateInputProfiles() {
    int profile_index = 0;
    const auto& current_profile =
        player_index < Settings::values.players.GetValue().size()
            ? Settings::values.players.GetValue()[player_index].profile_name
            : std::string{};
    const auto options = profileOptions();
    for (int i = 1; i < options.size(); ++i) {
        const QString name = options[i].toMap().value(QStringLiteral("text")).toString();
        if (current_profile == name.toStdString()) {
            profile_index = i;
            break;
        }
    }
    profile_index_ = profile_index;
    emit selectionChanged();
}

void ConfigureInputPlayer::RestoreDefaults() {
    for (int button_id = 0; button_id < Settings::NativeButton::NumButtons; ++button_id) {
        emulated_controller->SetButtonParam(button_id, DefaultButtonParam(button_id));
    }
    for (int analog_id = 0; analog_id < Settings::NativeAnalog::NumAnalogs; ++analog_id) {
        emulated_controller->SetStickParam(analog_id, DefaultAnalogParam(analog_id));
    }
    for (int motion_id = 0; motion_id < Settings::NativeMotion::NumMotions; ++motion_id) {
        emulated_controller->SetMotionParam(motion_id, DefaultMotionParam(motion_id));
    }
    UpdateUI();
    UpdateInputDeviceCombobox();
}

void ConfigureInputPlayer::ClearAll() {
    for (int button_id = 0; button_id < Settings::NativeButton::NumButtons; ++button_id) {
        emulated_controller->SetButtonParam(button_id, {});
    }
    for (int analog_id = 0; analog_id < Settings::NativeAnalog::NumAnalogs; ++analog_id) {
        emulated_controller->SetStickParam(analog_id, {});
    }
    for (int motion_id = 0; motion_id < Settings::NativeMotion::NumMotions; ++motion_id) {
        emulated_controller->SetMotionParam(motion_id, {});
    }
    UpdateUI();
    UpdateInputDevices();
}

void ConfigureInputPlayer::UpdateBindingTexts() {
    QVariantList buttons;
    buttons.reserve(Settings::NativeButton::NumButtons);
    for (int button = 0; button < Settings::NativeButton::NumButtons; ++button) {
        buttons.push_back(ButtonToText(emulated_controller->GetButtonParam(button)));
    }
    button_texts_ = buttons;

    const Common::ParamPackage zl_param =
        emulated_controller->GetButtonParam(Settings::NativeButton::ZL);
    if (zl_param.Has("threshold")) {
        zl_threshold_ = static_cast<int>(zl_param.Get("threshold", 0.5f) * 100.0f);
    }
    const Common::ParamPackage zr_param =
        emulated_controller->GetButtonParam(Settings::NativeButton::ZR);
    if (zr_param.Has("threshold")) {
        zr_threshold_ = static_cast<int>(zr_param.Get("threshold", 0.5f) * 100.0f);
    }

    QVariantList motions;
    motions.reserve(Settings::NativeMotion::NumMotions);
    for (int motion = 0; motion < Settings::NativeMotion::NumMotions; ++motion) {
        motions.push_back(ButtonToText(emulated_controller->GetMotionParam(motion)));
    }
    motion_texts_ = motions;
}

void ConfigureInputPlayer::UpdateAnalogData() {
    QVariantList analog_list;
    for (int analog_id = 0; analog_id < Settings::NativeAnalog::NumAnalogs; ++analog_id) {
        const Common::ParamPackage param = emulated_controller->GetStickParam(analog_id);
        QVariantList directions;
        for (int sub_button_id = 0; sub_button_id < ANALOG_SUB_BUTTONS_NUM; ++sub_button_id) {
            directions.push_back(AnalogToText(param, analog_sub_buttons[sub_button_id]));
        }
        const bool is_controller = input_subsystem->IsController(param);
        QVariantMap map;
        map.insert(QStringLiteral("directionTexts"), directions);
        map.insert(QStringLiteral("modifierText"),
                   ButtonToText(Common::ParamPackage{param.Get("modifier", "")}));
        map.insert(QStringLiteral("controllerMode"), is_controller);
        if (is_controller) {
            map.insert(QStringLiteral("deadzone"),
                       static_cast<int>(param.Get("deadzone", 0.15f) * 100));
            map.insert(QStringLiteral("modifierRange"), 50);
            map.insert(QStringLiteral("range"), static_cast<int>(param.Get("range", 0.95f) * 100));
        } else {
            map.insert(QStringLiteral("deadzone"), 15);
            map.insert(QStringLiteral("modifierRange"),
                       static_cast<int>(param.Get("modifier_scale", 0.5f) * 100));
            map.insert(QStringLiteral("range"), 95);
        }
        analog_list.push_back(map);
    }
    analog_data_ = analog_list;
}

void ConfigureInputPlayer::UpdateUI() {
    UpdateBindingTexts();
    UpdateAnalogData();
    emit bindingsChanged();
}

Core::HID::NpadStyleIndex ConfigureInputPlayer::CurrentControllerType() const {
    if (debug) {
        return Core::HID::NpadStyleIndex::Fullkey;
    }
    return GetControllerTypeFromIndex(controller_type_index_);
}

void ConfigureInputPlayer::UpdateLayoutFlags() {
    const Core::HID::NpadStyleIndex layout = CurrentControllerType();
    game_cube_layout_ = layout == Core::HID::NpadStyleIndex::GameCube;

    show_left_stick_ = layout != Core::HID::NpadStyleIndex::JoyconRight;
    show_right_stick_ = layout != Core::HID::NpadStyleIndex::JoyconLeft;
    show_dpad_ = layout != Core::HID::NpadStyleIndex::JoyconRight;
    show_face_buttons_ = layout != Core::HID::NpadStyleIndex::JoyconLeft;
    show_left_shoulder_ = layout != Core::HID::NpadStyleIndex::JoyconRight;
    show_right_shoulder_ = layout != Core::HID::NpadStyleIndex::JoyconLeft;
    show_mouse_panning_ = player_index == 0;

    if (debug) {
        show_motion_left_ = false;
        show_motion_right_ = false;
    } else {
        switch (layout) {
        case Core::HID::NpadStyleIndex::Fullkey:
        case Core::HID::NpadStyleIndex::JoyconLeft:
        case Core::HID::NpadStyleIndex::Handheld:
            show_motion_left_ = true;
            show_motion_right_ = false;
            break;
        case Core::HID::NpadStyleIndex::JoyconRight:
            show_motion_left_ = false;
            show_motion_right_ = true;
            break;
        case Core::HID::NpadStyleIndex::GameCube:
            show_motion_left_ = false;
            show_motion_right_ = false;
            break;
        case Core::HID::NpadStyleIndex::JoyconDual:
        default:
            show_motion_left_ = true;
            show_motion_right_ = true;
            break;
        }
    }

    QVariantList visible;
    visible.fill(true, Settings::NativeButton::NumButtons);
    using namespace Settings::NativeButton;
    visible[SLLeft] = layout == Core::HID::NpadStyleIndex::JoyconLeft;
    visible[SRLeft] = layout == Core::HID::NpadStyleIndex::JoyconLeft;
    visible[SLRight] = layout == Core::HID::NpadStyleIndex::JoyconRight;
    visible[SRRight] = layout == Core::HID::NpadStyleIndex::JoyconRight;
    visible[Plus] = layout != Core::HID::NpadStyleIndex::JoyconLeft;
    visible[Minus] = layout != Core::HID::NpadStyleIndex::JoyconRight &&
                     layout != Core::HID::NpadStyleIndex::GameCube;
    visible[Home] = layout != Core::HID::NpadStyleIndex::JoyconLeft;
    visible[Screenshot] = false;
    button_visible_ = visible;

    QVariantList enabled;
    enabled.fill(true, Settings::NativeButton::NumButtons);
    if (layout == Core::HID::NpadStyleIndex::GameCube) {
        enabled[Home] = false;
        enabled[LStick] = false;
        enabled[RStick] = false;
        enabled[L] = false;
    }
    if (debug) {
        enabled[Home] = false;
        enabled[Screenshot] = false;
    }
    button_enabled_ = enabled;

    emit layoutChanged();
}

void ConfigureInputPlayer::SetConnectableControllers() {
    index_controller_type_pairs.clear();

    const auto add_item = [&](Core::HID::NpadStyleIndex controller_type) {
        index_controller_type_pairs.emplace_back(
            static_cast<int>(index_controller_type_pairs.size()), controller_type);
    };

    add_item(Core::HID::NpadStyleIndex::Fullkey);
    add_item(Core::HID::NpadStyleIndex::JoyconDual);
    add_item(Core::HID::NpadStyleIndex::JoyconLeft);
    add_item(Core::HID::NpadStyleIndex::JoyconRight);
    if (player_index == 0) {
        add_item(Core::HID::NpadStyleIndex::Handheld);
    }
    add_item(Core::HID::NpadStyleIndex::GameCube);
    if (!enable_all_controllers_) {
        return;
    }
    add_item(Core::HID::NpadStyleIndex::Pokeball);
    add_item(Core::HID::NpadStyleIndex::NES);
    add_item(Core::HID::NpadStyleIndex::SNES);
    add_item(Core::HID::NpadStyleIndex::N64);
    add_item(Core::HID::NpadStyleIndex::SegaGenesis);
}

void ConfigureInputPlayer::SetEnableAllControllers(bool enabled) {
    if (enable_all_controllers_ == enabled) {
        return;
    }
    enable_all_controllers_ = enabled;
    if (debug || player_index == 9) {
        emit modelsChanged();
        return;
    }
    SetConnectableControllers();
    const auto list = models();
    bool still_available = false;
    for (const auto& entry : list) {
        if (entry.toMap().value(QStringLiteral("id")).toString() == model_id_) {
            still_available = true;
            break;
        }
    }
    if (!still_available) {
        const QString fallback = Sw2Available() && model_id_ == QStringLiteral("pro2")
                                     ? QStringLiteral("pro2")
                                     : QStringLiteral("pro");
        for (int i = 0; i < list.size(); ++i) {
            if (list[i].toMap().value(QStringLiteral("id")).toString() == fallback) {
                setModel(i);
                break;
            }
        }
        const auto fallback_list = models();
        for (const auto& entry : fallback_list) {
            if (entry.toMap().value(QStringLiteral("id")).toString() == fallback) {
                const int type_index = entry.toMap().value(QStringLiteral("typeIndex")).toInt();
                model_id_ = fallback;
                if (type_index != controller_type_index_) {
                    setControllerType(type_index);
                } else {
                    emit selectionChanged();
                }
                break;
            }
        }
    }
    emit modelsChanged();
    emit selectionChanged();
}

Core::HID::NpadStyleIndex ConfigureInputPlayer::GetControllerTypeFromIndex(int index) const {
    const auto it = std::find_if(index_controller_type_pairs.begin(),
                                 index_controller_type_pairs.end(),
                                 [index](const auto& pair) { return pair.first == index; });
    if (it == index_controller_type_pairs.end()) {
        return Core::HID::NpadStyleIndex::Fullkey;
    }
    return it->second;
}

int ConfigureInputPlayer::GetIndexFromControllerType(Core::HID::NpadStyleIndex type) const {
    const auto it = std::find_if(index_controller_type_pairs.begin(),
                                 index_controller_type_pairs.end(),
                                 [type](const auto& pair) { return pair.second == type; });
    if (it == index_controller_type_pairs.end()) {
        return -1;
    }
    return it->first;
}

void ConfigureInputPlayer::UpdateMappingWithDefaults() {
    if (device_index_ == 0) {
        return;
    }

    for (int button_id = 0; button_id < Settings::NativeButton::NumButtons; ++button_id) {
        emulated_controller->SetButtonParam(button_id, {});
    }
    for (int analog_id = 0; analog_id < Settings::NativeAnalog::NumAnalogs; ++analog_id) {
        emulated_controller->SetStickParam(analog_id, {});
    }
    for (int motion_id = 0; motion_id < Settings::NativeMotion::NumMotions; ++motion_id) {
        emulated_controller->SetMotionParam(motion_id, {});
    }

    if (device_index_ == 1 || device_index_ == 2) {
        for (int button_id = 0; button_id < Settings::NativeButton::NumButtons; ++button_id) {
            emulated_controller->SetButtonParam(
                button_id, Common::ParamPackage{InputCommon::GenerateKeyboardParam(
                               QtConfig::default_buttons[button_id])});
        }
        for (int analog_id = 0; analog_id < Settings::NativeAnalog::NumAnalogs; ++analog_id) {
            Common::ParamPackage analog_param{};
            for (int sub_button_id = 0; sub_button_id < ANALOG_SUB_BUTTONS_NUM; ++sub_button_id) {
                Common::ParamPackage params{InputCommon::GenerateKeyboardParam(
                    QtConfig::default_analogs[analog_id][sub_button_id])};
                SetAnalogParam(params, analog_param, analog_sub_buttons[sub_button_id]);
            }
            analog_param.Set("modifier", InputCommon::GenerateKeyboardParam(
                                             QtConfig::default_stick_mod[analog_id]));
            emulated_controller->SetStickParam(analog_id, analog_param);
        }
        for (int motion_id = 0; motion_id < Settings::NativeMotion::NumMotions; ++motion_id) {
            emulated_controller->SetMotionParam(
                motion_id, Common::ParamPackage{InputCommon::GenerateKeyboardParam(
                               QtConfig::default_motions[motion_id])});
        }
        if (device_index_ == 1) {
            UpdateUI();
            return;
        }
    }

    if (device_index_ < 0 || static_cast<size_t>(device_index_) >= input_devices.size()) {
        return;
    }
    const auto& device = input_devices[device_index_];
    const auto button_mappings = input_subsystem->GetButtonMappingForDevice(device);
    const auto analog_mappings = input_subsystem->GetAnalogMappingForDevice(device);
    const auto motion_mappings = input_subsystem->GetMotionMappingForDevice(device);
    for (const auto& [index, param] : button_mappings) {
        emulated_controller->SetButtonParam(index, param);
    }
    for (const auto& [index, param] : analog_mappings) {
        emulated_controller->SetStickParam(index, param);
    }
    for (const auto& [index, param] : motion_mappings) {
        emulated_controller->SetMotionParam(index, param);
    }
    UpdateUI();
}

void ConfigureInputPlayer::StartPolling(
    int button_id, std::function<void(const Common::ParamPackage&)> new_input_setter,
    InputCommon::Polling::InputType type) {
    if (timeout_timer->isActive()) {
        return;
    }
    input_setter = std::move(new_input_setter);
    input_subsystem->BeginMapping(type);

    QWidget* target = host_widget_ != nullptr ? host_widget_ : View();
    if (target != nullptr) {
        if (ShouldGrabMouse()) {
            target->grabMouse();
        }
        target->grabKeyboard();
        target->setFocus();
    }

    if (preview_ != nullptr) {
        if (type == InputCommon::Polling::InputType::Button) {
            preview_->BeginMappingButton(button_id);
        } else if (type == InputCommon::Polling::InputType::Stick) {
            preview_->BeginMappingAnalog(button_id);
        }
    }

    timeout_timer->start(4000);
    poll_timer->start(25);
}

void ConfigureInputPlayer::SetPollingResult(const Common::ParamPackage& params, bool abort) {
    timeout_timer->stop();
    poll_timer->stop();
    input_subsystem->StopMapping();

    QWidget* target = host_widget_ != nullptr ? host_widget_ : View();
    if (target != nullptr) {
        if (ShouldGrabMouse()) {
            target->releaseMouse();
        }
        target->releaseKeyboard();
    }

    if (!abort && input_setter) {
        const BindingConflict conflict = FindBindingConflict(
            params, static_cast<int>(pending_kind_), pending_primary_, pending_secondary_);
        QString hotkey_conflict;
        if (pending_kind_ != PendingKind::Motion &&
            pending_kind_ != PendingKind::AnalogButton &&
            pending_kind_ != PendingKind::AnalogModifier && hotkey_conflict_checker_) {
            hotkey_conflict = hotkey_conflict_checker_(params);
        }
        if (!hotkey_conflict.isEmpty()) {
            emit toast(tr("%1 is already bound to %2").arg(ButtonToText(params), hotkey_conflict),
                       true);
            abort = true;
        } else if (conflict.IsSet()) {
            int action = std::clamp(UISettings::values.binding_conflict_action.GetValue(), 0, 2);
            if (action == 0) {
                QMessageBox dialog(window());
                dialog.setWindowTitle(tr("Binding Conflict"));
                dialog.setIcon(QMessageBox::Question);
                dialog.setText(tr("%1 is already used by %2.")
                                   .arg(ButtonToText(params), conflict.label));
                dialog.setInformativeText(
                    tr("Unbind %1, or swap its binding with the %2 binding.")
                        .arg(conflict.label, PendingBindingLabel()));
                auto* unbind_button =
                    dialog.addButton(tr("Unbind other"), QMessageBox::AcceptRole);
                auto* swap_button = dialog.addButton(tr("Swap"), QMessageBox::AcceptRole);
                dialog.addButton(QMessageBox::Cancel);
                dialog.setDefaultButton(swap_button);
                auto* always_box = new QCheckBox(tr("Always do this"), &dialog);
                dialog.setCheckBox(always_box);
                dialog.exec();
                if (dialog.clickedButton() == unbind_button) {
                    action = 1;
                } else if (dialog.clickedButton() == swap_button) {
                    action = 2;
                } else {
                    action = 0;
                }
                if (action != 0 && always_box->isChecked()) {
                    UISettings::values.binding_conflict_action.SetValue(action);
                }
            }
            if (action == 1) {
                SetBindingConflictParam(conflict, {});
                emit toast(tr("Unbound %1").arg(conflict.label), false);
            } else if (action == 2) {
                Common::ParamPackage previous;
                if (pending_kind_ == PendingKind::Button) {
                    previous = emulated_controller->GetButtonParam(pending_primary_);
                } else if (pending_kind_ == PendingKind::AnalogButton) {
                    const auto stick = emulated_controller->GetStickParam(pending_primary_);
                    previous = Common::ParamPackage{
                        stick.Get(analog_sub_buttons[pending_secondary_], "")};
                } else if (pending_kind_ == PendingKind::AnalogModifier) {
                    const auto stick = emulated_controller->GetStickParam(pending_primary_);
                    previous = Common::ParamPackage{stick.Get("modifier", "")};
                }
                SetBindingConflictParam(conflict, previous);
                emit toast(previous.Has("engine") ? tr("Bindings swapped") : tr("Binding moved"),
                           false);
            } else {
                abort = true;
            }
        }
    }
    if (!abort && input_setter) {
        (*input_setter)(params);
    }

    pending_kind_ = PendingKind::None;
    pending_primary_ = -1;
    pending_secondary_ = -1;
    UpdateUI();
    UpdateInputDeviceCombobox();
    if (preview_ != nullptr) {
        preview_->EndMapping();
    }
    input_setter = std::nullopt;
}

bool ConfigureInputPlayer::IsInputAcceptable(const Common::ParamPackage& params) const {
    if (device_index_ == 0) {
        return true;
    }
    if (params.Has("motion")) {
        return true;
    }
    if (device_index_ == 1 || device_index_ == 2) {
        return params.Get("engine", "") == "keyboard" || params.Get("engine", "") == "mouse";
    }
    if (device_index_ < 0 || static_cast<size_t>(device_index_) >= input_devices.size()) {
        return false;
    }
    const auto& current_input_device = input_devices[device_index_];
    return params.Get("engine", "") == current_input_device.Get("engine", "") &&
           (params.Get("guid", "") == current_input_device.Get("guid", "") ||
            params.Get("guid", "") == current_input_device.Get("guid2", "")) &&
           params.Get("port", 0) == current_input_device.Get("port", 0);
}

void ConfigureInputPlayer::configureButton(int button_id) {
    if (button_id < 0 || button_id >= Settings::NativeButton::NumButtons
        || timeout_timer->isActive()) {
        return;
    }
    if (button_texts_.size() < Settings::NativeButton::NumButtons) {
        UpdateBindingTexts();
    }
    pending_kind_ = PendingKind::Button;
    pending_primary_ = button_id;
    pending_secondary_ = -1;
    button_texts_[button_id] = tr("[waiting]");
    emit bindingsChanged();

    StartPolling(
        button_id,
        [this, button_id](const Common::ParamPackage& params) {
            emulated_controller->SetButtonParam(button_id, params);
        },
        InputCommon::Polling::InputType::Button);
}

void ConfigureInputPlayer::configureAnalogButton(int analog_id, int sub_button_id) {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs || sub_button_id < 0
        || sub_button_id >= ANALOG_SUB_BUTTONS_NUM || timeout_timer->isActive()) {
        return;
    }
    if (!map_analog_stick_accepted) {
        map_analog_stick_accepted =
            QMessageBox::information(
                window(), tr("Map Analog Stick"),
                tr("After pressing OK, first move your joystick horizontally, and then vertically.\n"
                   "To invert the axes, first move your joystick vertically, and then horizontally."),
                QMessageBox::Ok | QMessageBox::Cancel) == QMessageBox::Ok;
        if (!map_analog_stick_accepted) {
            return;
        }
    }

    if (analog_data_.size() <= analog_id) {
        UpdateAnalogData();
    }
    QVariantList list = analog_data_;
    QVariantMap map = list[analog_id].toMap();
    QVariantList directions = map.value(QStringLiteral("directionTexts")).toList();
    if (directions.size() > sub_button_id) {
        directions[sub_button_id] = tr("[waiting]");
    }
    map.insert(QStringLiteral("directionTexts"), directions);
    list[analog_id] = map;
    analog_data_ = list;
    pending_kind_ = PendingKind::AnalogButton;
    pending_primary_ = analog_id;
    pending_secondary_ = sub_button_id;
    emit bindingsChanged();

    StartPolling(
        analog_id,
        [this, analog_id, sub_button_id](const Common::ParamPackage& params) {
            Common::ParamPackage param = emulated_controller->GetStickParam(analog_id);
            SetAnalogParam(params, param, analog_sub_buttons[sub_button_id]);
            if (input_subsystem->IsStickInverted(param)) {
                switch (analog_id) {
                case Settings::NativeAnalog::LStick: {
                    const bool invert_value = param.Get("invert_x", "+") == "-";
                    param.Set("invert_x", invert_value ? "+" : "-");
                    break;
                }
                case Settings::NativeAnalog::RStick: {
                    const bool invert_value = param.Get("invert_y", "+") == "-";
                    param.Set("invert_y", invert_value ? "+" : "-");
                    break;
                }
                default:
                    break;
                }
            }
            emulated_controller->SetStickParam(analog_id, param);
        },
        InputCommon::Polling::InputType::Stick);
}

void ConfigureInputPlayer::configureModifier(int analog_id) {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs
        || timeout_timer->isActive()) {
        return;
    }
    if (analog_data_.size() <= analog_id) {
        UpdateAnalogData();
    }
    QVariantList list = analog_data_;
    QVariantMap map = list[analog_id].toMap();
    map.insert(QStringLiteral("modifierText"), tr("[waiting]"));
    list[analog_id] = map;
    analog_data_ = list;
    pending_kind_ = PendingKind::AnalogModifier;
    pending_primary_ = analog_id;
    pending_secondary_ = -1;
    emit bindingsChanged();

    StartPolling(
        analog_id,
        [this, analog_id](const Common::ParamPackage& params) {
            Common::ParamPackage param = emulated_controller->GetStickParam(analog_id);
            param.Set("modifier", params.Serialize());
            emulated_controller->SetStickParam(analog_id, param);
        },
        InputCommon::Polling::InputType::Button);
}

void ConfigureInputPlayer::configureMotion(int motion_id) {
    if (motion_id < 0 || motion_id >= Settings::NativeMotion::NumMotions
        || timeout_timer->isActive()) {
        return;
    }
    if (motion_texts_.size() < Settings::NativeMotion::NumMotions) {
        UpdateBindingTexts();
    }
    pending_kind_ = PendingKind::Motion;
    pending_primary_ = motion_id;
    pending_secondary_ = -1;
    motion_texts_[motion_id] = tr("Shake!");
    emit bindingsChanged();

    StartPolling(
        motion_id,
        [this, motion_id](const Common::ParamPackage& params) {
            emulated_controller->SetMotionParam(motion_id, params);
        },
        InputCommon::Polling::InputType::Motion);
}

void ConfigureInputPlayer::openMousePanningDialog() {
    if (player_index != 0 || input_subsystem == nullptr) {
        return;
    }
    const auto right_stick_param =
        emulated_controller->GetStickParam(Settings::NativeAnalog::RStick);
    ConfigureMousePanning dialog(window(), input_subsystem,
                                 right_stick_param.Get("deadzone", 0.0f),
                                 right_stick_param.Get("range", 1.0f));
    if (dialog.exec() == QDialog::Accepted) {
        dialog.ApplyConfiguration();
    }
}

void ConfigureInputPlayer::showButtonMenu(int button_id, int global_x, int global_y) {
    if (button_id < 0 || button_id >= Settings::NativeButton::NumButtons) {
        return;
    }
    QMenu context_menu(window());
    Common::ParamPackage param = emulated_controller->GetButtonParam(button_id);
    context_menu.addAction(tr("Clear"), [&] {
        emulated_controller->SetButtonParam(button_id, {});
        UpdateUI();
    });
    if (param.Has("code") || param.Has("button") || param.Has("hat")) {
        context_menu.addAction(tr("Invert button"), [&] {
            const bool invert_value = !param.Get("inverted", false);
            param.Set("inverted", invert_value);
            emulated_controller->SetButtonParam(button_id, param);
            UpdateUI();
        });
        context_menu.addAction(tr("Toggle button"), [&] {
            const bool toggle_value = !param.Get("toggle", false);
            param.Set("toggle", toggle_value);
            emulated_controller->SetButtonParam(button_id, param);
            UpdateUI();
        });
        context_menu.addAction(tr("Turbo button"), [&] {
            const bool turbo_value = !param.Get("turbo", false);
            param.Set("turbo", turbo_value);
            emulated_controller->SetButtonParam(button_id, param);
            UpdateUI();
        });
    }
    if (param.Has("axis")) {
        context_menu.addAction(tr("Invert axis"), [&] {
            const bool toggle_value = !(param.Get("invert", "+") == "-");
            param.Set("invert", toggle_value ? "-" : "+");
            emulated_controller->SetButtonParam(button_id, param);
            UpdateUI();
        });
        context_menu.addAction(tr("Invert button"), [&] {
            const bool invert_value = !param.Get("inverted", false);
            param.Set("inverted", invert_value);
            emulated_controller->SetButtonParam(button_id, param);
            UpdateUI();
        });
        context_menu.addAction(tr("Set threshold"), [&] {
            const int button_threshold =
                static_cast<int>(param.Get("threshold", 0.5f) * 100.0f);
            const int new_threshold = QInputDialog::getInt(
                window(), tr("Set threshold"), tr("Choose a value between 0% and 100%"),
                button_threshold, 0, 100);
            param.Set("threshold", new_threshold / 100.0f);
            if (button_id == Settings::NativeButton::ZL) {
                zl_threshold_ = new_threshold;
            }
            if (button_id == Settings::NativeButton::ZR) {
                zr_threshold_ = new_threshold;
            }
            emulated_controller->SetButtonParam(button_id, param);
            UpdateUI();
        });
        context_menu.addAction(tr("Toggle axis"), [&] {
            const bool toggle_value = !param.Get("toggle", false);
            param.Set("toggle", toggle_value);
            emulated_controller->SetButtonParam(button_id, param);
            UpdateUI();
        });
    }
    context_menu.exec(QPoint(global_x, global_y));
}

void ConfigureInputPlayer::showAnalogMenu(int analog_id, int sub_button_id, int global_x,
                                          int global_y) {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs || sub_button_id < 0
        || sub_button_id >= ANALOG_SUB_BUTTONS_NUM) {
        return;
    }
    QMenu context_menu(window());
    Common::ParamPackage param = emulated_controller->GetStickParam(analog_id);
    context_menu.addAction(tr("Clear"), [&] {
        if (param.Get("engine", "") != "analog_from_button") {
            emulated_controller->SetStickParam(analog_id, {});
            UpdateUI();
            return;
        }
        switch (sub_button_id) {
        case 0:
            param.Erase("up");
            break;
        case 1:
            param.Erase("down");
            break;
        case 2:
            param.Erase("left");
            break;
        case 3:
            param.Erase("right");
            break;
        }
        emulated_controller->SetStickParam(analog_id, param);
        UpdateUI();
    });
    context_menu.addAction(tr("Center axis"), [&] {
        const auto stick_value = emulated_controller->GetSticksValues()[analog_id];
        const float offset_x = stick_value.x.properties.offset;
        const float offset_y = stick_value.y.properties.offset;
        float raw_value_x = stick_value.x.raw_value;
        float raw_value_y = stick_value.y.raw_value;
        if (std::abs(offset_x) < 0.5f) {
            if (raw_value_x > 0) {
                raw_value_x *= 1 + offset_x;
            } else {
                raw_value_x *= 1 - offset_x;
            }
        }
        if (std::abs(offset_x) < 0.5f) {
            if (raw_value_y > 0) {
                raw_value_y *= 1 + offset_y;
            } else {
                raw_value_y *= 1 - offset_y;
            }
        }
        param.Set("offset_x", -raw_value_x + offset_x);
        param.Set("offset_y", -raw_value_y + offset_y);
        emulated_controller->SetStickParam(analog_id, param);
    });
    context_menu.addAction(tr("Invert axis"), [&] {
        if (sub_button_id == 2 || sub_button_id == 3) {
            const bool invert_value = param.Get("invert_x", "+") == "-";
            param.Set("invert_x", invert_value ? "+" : "-");
            emulated_controller->SetStickParam(analog_id, param);
        }
        if (sub_button_id == 0 || sub_button_id == 1) {
            const bool invert_value = param.Get("invert_y", "+") == "-";
            param.Set("invert_y", invert_value ? "+" : "-");
            emulated_controller->SetStickParam(analog_id, param);
        }
        UpdateUI();
    });
    context_menu.exec(QPoint(global_x, global_y));
}

void ConfigureInputPlayer::showModifierMenu(int analog_id, int global_x, int global_y) {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs) {
        return;
    }
    QMenu context_menu(window());
    Common::ParamPackage param = emulated_controller->GetStickParam(analog_id);
    context_menu.addAction(tr("Clear"), [&] {
        param.Set("modifier", "");
        emulated_controller->SetStickParam(analog_id, param);
        UpdateUI();
    });
    context_menu.addAction(tr("Toggle button"), [&] {
        Common::ParamPackage modifier_param{param.Get("modifier", "")};
        const bool toggle_value = !modifier_param.Get("toggle", false);
        modifier_param.Set("toggle", toggle_value);
        param.Set("modifier", modifier_param.Serialize());
        emulated_controller->SetStickParam(analog_id, param);
        UpdateUI();
    });
    context_menu.addAction(tr("Invert button"), [&] {
        Common::ParamPackage modifier_param{param.Get("modifier", "")};
        const bool invert_value = !modifier_param.Get("inverted", false);
        modifier_param.Set("inverted", invert_value);
        param.Set("modifier", modifier_param.Serialize());
        emulated_controller->SetStickParam(analog_id, param);
        UpdateUI();
    });
    context_menu.exec(QPoint(global_x, global_y));
}

void ConfigureInputPlayer::showMotionMenu(int motion_id, int global_x, int global_y) {
    if (motion_id < 0 || motion_id >= Settings::NativeMotion::NumMotions) {
        return;
    }
    QMenu context_menu(window());
    Common::ParamPackage param = emulated_controller->GetMotionParam(motion_id);
    context_menu.addAction(tr("Clear"), [&] {
        emulated_controller->SetMotionParam(motion_id, {});
        UpdateUI();
    });
    if (param.Has("motion")) {
        context_menu.addAction(tr("Set gyro threshold"), [&] {
            const int gyro_threshold = static_cast<int>(param.Get("threshold", 0.007f) * 1000.0f);
            const int new_threshold = QInputDialog::getInt(
                window(), tr("Set threshold"), tr("Choose a value between 0% and 100%"),
                gyro_threshold, 0, 100);
            param.Set("threshold", new_threshold / 1000.0f);
            emulated_controller->SetMotionParam(motion_id, param);
        });
        context_menu.addAction(tr("Calibrate sensor"), [&] {
            emulated_controller->StartMotionCalibration();
        });
    }
    context_menu.exec(QPoint(global_x, global_y));
}

void ConfigureInputPlayer::setTriggerThreshold(int button_id, int value) {
    if (button_id == Settings::NativeButton::ZL) {
        zl_threshold_ = value;
    } else if (button_id == Settings::NativeButton::ZR) {
        zr_threshold_ = value;
    } else {
        return;
    }
    Common::ParamPackage param = emulated_controller->GetButtonParam(button_id);
    if (param.Has("threshold")) {
        param.Set("threshold", value / 100.0f);
        emulated_controller->SetButtonParam(button_id, param);
    }
    emit bindingsChanged();
}

void ConfigureInputPlayer::setAnalogDeadzone(int analog_id, int value) {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs) {
        return;
    }
    Common::ParamPackage param = emulated_controller->GetStickParam(analog_id);
    param.Set("deadzone", value / 100.0f);
    emulated_controller->SetStickParam(analog_id, param);
    UpdateAnalogData();
    emit bindingsChanged();
}

void ConfigureInputPlayer::setAnalogModifierRange(int analog_id, int value) {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs) {
        return;
    }
    Common::ParamPackage param = emulated_controller->GetStickParam(analog_id);
    param.Set("modifier_scale", value / 100.0f);
    emulated_controller->SetStickParam(analog_id, param);
    UpdateAnalogData();
    emit bindingsChanged();
}

void ConfigureInputPlayer::setAnalogRange(int analog_id, int value) {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs) {
        return;
    }
    Common::ParamPackage param = emulated_controller->GetStickParam(analog_id);
    param.Set("range", value / 100.0f);
    emulated_controller->SetStickParam(analog_id, param);
    UpdateAnalogData();
    emit bindingsChanged();
}

void ConfigureInputPlayer::mousePressEvent(QMouseEvent* event) {
    if (!input_setter || !event) {
        return;
    }
    const auto button = GRenderWindow::QtButtonToMouseButton(event->button());
    input_subsystem->GetMouse()->PressButton(0, 0, button);
    input_subsystem->GetMouse()->NotifyChanged();
}

void ConfigureInputPlayer::wheelEvent(QWheelEvent* event) {
    if (!input_setter || !event) {
        return;
    }
    const int x = event->angleDelta().x();
    const int y = event->angleDelta().y();
    input_subsystem->GetMouse()->MouseWheelChange(x, y);
    input_subsystem->GetMouse()->NotifyChanged();
}

void ConfigureInputPlayer::keyPressEvent(QKeyEvent* event) {
    if (!input_setter || !event) {
        return;
    }
    event->ignore();
    if (event->key() == Qt::Key_Escape) {
        CancelPolling();
        return;
    }
    input_subsystem->GetKeyboard()->PressKey(event->key());
}

bool ConfigureInputPlayer::eventFilter(QObject* object, QEvent* event) {
    if ((object == View() || object == host_widget_) && input_setter) {
        switch (event->type()) {
        case QEvent::KeyPress:
            keyPressEvent(static_cast<QKeyEvent*>(event));
            return true;
        case QEvent::MouseButtonPress:
            mousePressEvent(static_cast<QMouseEvent*>(event));
            return true;
        case QEvent::MouseButtonRelease:
            return true;
        case QEvent::Wheel:
            wheelEvent(static_cast<QWheelEvent*>(event));
            return true;
        default:
            break;
        }
    }
    return QmlTab::eventFilter(object, event);
}

void ConfigureInputPlayer::loadProfile(int index) {
    profile_index_ = index;
    emit selectionChanged();
    LoadProfile();
}

void ConfigureInputPlayer::newProfile() {
    CreateProfile();
}

void ConfigureInputPlayer::deleteProfile() {
    DeleteProfile();
}

void ConfigureInputPlayer::saveProfile() {
    SaveProfile();
}


void ConfigureInputPlayer::SetInputHost(QWidget* host) {
    host_widget_ = host;
    if (host_widget_ != nullptr) {
        host_widget_->installEventFilter(this);
    }
}

void ConfigureInputPlayer::SetHotkeyConflictChecker(
    std::function<QString(const Common::ParamPackage&)> checker) {
    hotkey_conflict_checker_ = std::move(checker);
}

bool ConfigureInputPlayer::IsPollingInput() const {
    return input_setter.has_value() || timeout_timer->isActive();
}

void ConfigureInputPlayer::CancelPolling() {
    if (input_setter || timeout_timer->isActive()) {
        SetPollingResult({}, true);
    }
}

bool ConfigureInputPlayer::HandleHostEvent(QEvent* event) {
    if (!input_setter || event == nullptr) {
        return false;
    }
    switch (event->type()) {
    case QEvent::KeyPress:
        keyPressEvent(static_cast<QKeyEvent*>(event));
        return true;
    case QEvent::MouseButtonPress:
        mousePressEvent(static_cast<QMouseEvent*>(event));
        return true;
    case QEvent::MouseButtonRelease:
        return true;
    case QEvent::Wheel:
        wheelEvent(static_cast<QWheelEvent*>(event));
        return true;
    default:
        return false;
    }
}

Common::ParamPackage ConfigureInputPlayer::DefaultButtonParam(int button_id) const {
    if (button_id < 0 || button_id >= Settings::NativeButton::NumButtons) {
        return {};
    }
    if (device_index_ > 2 &&
        static_cast<std::size_t>(device_index_) < input_devices.size()) {
        const auto mapping =
            input_subsystem->GetButtonMappingForDevice(input_devices[device_index_]);
        const auto it = mapping.find(static_cast<Settings::NativeButton::Values>(button_id));
        if (it != mapping.end()) {
            return it->second;
        }
    }
    return Common::ParamPackage{
        InputCommon::GenerateKeyboardParam(QtConfig::default_buttons[button_id])};
}

Common::ParamPackage ConfigureInputPlayer::DefaultAnalogParam(int analog_id) const {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs) {
        return {};
    }
    if (device_index_ > 2 &&
        static_cast<std::size_t>(device_index_) < input_devices.size()) {
        const auto mapping =
            input_subsystem->GetAnalogMappingForDevice(input_devices[device_index_]);
        const auto it = mapping.find(static_cast<Settings::NativeAnalog::Values>(analog_id));
        if (it != mapping.end()) {
            return it->second;
        }
    }
    return Common::ParamPackage{InputCommon::GenerateAnalogParamFromKeys(
        QtConfig::default_analogs[analog_id][0], QtConfig::default_analogs[analog_id][1],
        QtConfig::default_analogs[analog_id][2], QtConfig::default_analogs[analog_id][3],
        QtConfig::default_stick_mod[analog_id], 0.5f)};
}

Common::ParamPackage ConfigureInputPlayer::DefaultMotionParam(int motion_id) const {
    if (motion_id < 0 || motion_id >= Settings::NativeMotion::NumMotions) {
        return {};
    }
    if (device_index_ > 2 &&
        static_cast<std::size_t>(device_index_) < input_devices.size()) {
        const auto mapping =
            input_subsystem->GetMotionMappingForDevice(input_devices[device_index_]);
        const auto it = mapping.find(static_cast<Settings::NativeMotion::Values>(motion_id));
        if (it != mapping.end()) {
            return it->second;
        }
    }
    return Common::ParamPackage{
        InputCommon::GenerateKeyboardParam(QtConfig::default_motions[motion_id])};
}

void ConfigureInputPlayer::resetButtonDefault(int button_id) {
    if (button_id < 0 || button_id >= Settings::NativeButton::NumButtons) {
        return;
    }
    emulated_controller->SetButtonParam(button_id, DefaultButtonParam(button_id));
    UpdateUI();
    UpdateInputDeviceCombobox();
}

void ConfigureInputPlayer::resetAnalogDefault(int analog_id) {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs) {
        return;
    }
    emulated_controller->SetStickParam(analog_id, DefaultAnalogParam(analog_id));
    UpdateUI();
}

void ConfigureInputPlayer::resetAnalogModifierDefault(int analog_id) {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs) {
        return;
    }
    const auto param_default = DefaultAnalogParam(analog_id);
    Common::ParamPackage param = emulated_controller->GetStickParam(analog_id);
    param.Set("modifier", param_default.Get("modifier", ""));
    param.Set("modifier_scale", param_default.Get("modifier_scale", 0.5f));
    emulated_controller->SetStickParam(analog_id, param);
    UpdateUI();
}

void ConfigureInputPlayer::resetMotionDefault(int motion_id) {
    if (motion_id < 0 || motion_id >= Settings::NativeMotion::NumMotions) {
        return;
    }
    emulated_controller->SetMotionParam(motion_id, DefaultMotionParam(motion_id));
    UpdateUI();
}

bool ConfigureInputPlayer::isDefaultButton(int button_id) const {
    if (button_id < 0 || button_id >= Settings::NativeButton::NumButtons) {
        return true;
    }
    return emulated_controller->GetButtonParam(button_id).Serialize() ==
           DefaultButtonParam(button_id).Serialize();
}

bool ConfigureInputPlayer::isDefaultAnalogDirection(int analog_id, int direction) const {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs || direction < 0 ||
        direction >= ANALOG_SUB_BUTTONS_NUM) {
        return true;
    }
    return AnalogToText(emulated_controller->GetStickParam(analog_id),
                        analog_sub_buttons[direction]) ==
           AnalogToText(DefaultAnalogParam(analog_id), analog_sub_buttons[direction]);
}

bool ConfigureInputPlayer::isDefaultAnalogModifier(int analog_id) const {
    if (analog_id < 0 || analog_id >= Settings::NativeAnalog::NumAnalogs) {
        return true;
    }
    return emulated_controller->GetStickParam(analog_id).Get("modifier", "") ==
           DefaultAnalogParam(analog_id).Get("modifier", "");
}

bool ConfigureInputPlayer::isDefaultMotion(int motion_id) const {
    if (motion_id < 0 || motion_id >= Settings::NativeMotion::NumMotions) {
        return true;
    }
    return emulated_controller->GetMotionParam(motion_id).Serialize() ==
           DefaultMotionParam(motion_id).Serialize();
}

ConfigureInputPlayer::BindingConflict ConfigureInputPlayer::FindBindingConflict(
    const Common::ParamPackage& params, int kind, int primary, int secondary) const {
    if (kind == static_cast<int>(PendingKind::Motion)) {
        return {};
    }
    const auto serialized = params.Serialize();
    for (int index = 0; index < Settings::NativeButton::NumButtons; ++index) {
        if (kind == static_cast<int>(PendingKind::Button) && index == primary) {
            continue;
        }
        const auto existing = emulated_controller->GetButtonParam(index);
        if (existing.Has("engine") && existing.Serialize() == serialized) {
            return {BindingConflict::Kind::Button, index, -1, NativeButtonLabel(index)};
        }
    }
    for (int analog = 0; analog < Settings::NativeAnalog::NumAnalogs; ++analog) {
        const auto stick = emulated_controller->GetStickParam(analog);
        if (stick.Get("engine", "") != "analog_from_button") {
            continue;
        }
        for (int dir = 0; dir < ANALOG_SUB_BUTTONS_NUM; ++dir) {
            if (kind == static_cast<int>(PendingKind::AnalogButton) && analog == primary &&
                dir == secondary) {
                continue;
            }
            const auto dir_param = Common::ParamPackage{stick.Get(analog_sub_buttons[dir], "")};
            if (dir_param.Has("engine") && dir_param.Serialize() == serialized) {
                return {BindingConflict::Kind::AnalogDirection, analog, dir,
                        tr("Stick %1 %2").arg(QString::number(analog + 1),
                                              QLatin1String(analog_sub_buttons[dir].c_str()))};
            }
        }
    }
    return {};
}

QString ConfigureInputPlayer::PendingBindingLabel() const {
    switch (pending_kind_) {
    case PendingKind::Button:
        return NativeButtonLabel(pending_primary_);
    case PendingKind::AnalogButton:
        return tr("Stick %1 %2")
            .arg(QString::number(pending_primary_ + 1),
                 QLatin1String(analog_sub_buttons[pending_secondary_].c_str()));
    case PendingKind::AnalogModifier:
        return tr("Stick %1 Modifier").arg(QString::number(pending_primary_ + 1));
    case PendingKind::Motion:
        return tr("Motion %1").arg(QString::number(pending_primary_ + 1));
    default:
        return {};
    }
}

void ConfigureInputPlayer::SetBindingConflictParam(const BindingConflict& conflict,
                                                   const Common::ParamPackage& param) {
    if (conflict.kind == BindingConflict::Kind::Button) {
        emulated_controller->SetButtonParam(conflict.primary, param);
        return;
    }
    if (conflict.kind == BindingConflict::Kind::AnalogDirection) {
        auto stick = emulated_controller->GetStickParam(conflict.primary);
        if (stick.Get("engine", "") != "analog_from_button") {
            stick = Common::ParamPackage{{"engine", "analog_from_button"}};
        }
        stick.Set(analog_sub_buttons[conflict.secondary], param.Serialize());
        emulated_controller->SetStickParam(conflict.primary, stick);
    }
}

bool ConfigureInputPlayer::beginSetupPreview(int model_index, int device_index) {
    const auto list = models();
    if (setup_snapshot_ || model_index < 0 || model_index >= list.size() || device_index < -1 ||
        (device_index >= 0 && static_cast<std::size_t>(device_index) >= input_devices.size())) {
        return false;
    }

    SetupSnapshot snapshot;
    snapshot.active_controller = emulated_controller;
    snapshot.type_index = controller_type_index_;
    snapshot.device_index = device_index_;
    snapshot.model_id = model_id_;
    snapshot.console_docked = console_input_ ? console_input_->property("consoleDocked").toBool()
                                             : false;

    const auto save_controller = [&snapshot](Core::HID::EmulatedController* controller) {
        SetupControllerSnapshot state;
        state.controller = controller;
        state.type = controller->GetNpadStyleIndex(true);
        state.connected = controller->IsConnected(true);
        for (std::size_t i = 0; i < state.buttons.size(); ++i) {
            state.buttons[i] = controller->GetButtonParam(i);
        }
        for (std::size_t i = 0; i < state.sticks.size(); ++i) {
            state.sticks[i] = controller->GetStickParam(i);
        }
        for (std::size_t i = 0; i < state.motions.size(); ++i) {
            state.motions[i] = controller->GetMotionParam(i);
        }
        snapshot.controllers.push_back(std::move(state));
    };

    if (player_index == 0) {
        save_controller(hid_core.GetEmulatedController(Core::HID::NpadIdType::Player1));
        save_controller(hid_core.GetEmulatedController(Core::HID::NpadIdType::Handheld));
    } else {
        save_controller(emulated_controller);
    }
    setup_snapshot_ = std::move(snapshot);
    setModel(model_index);
    if (device_index >= 0) {
        activateDevice(device_index);
    }
    return true;
}

void ConfigureInputPlayer::finishSetupPreview(bool accept) {
    if (!setup_snapshot_) {
        return;
    }
    SetupSnapshot snapshot = std::move(*setup_snapshot_);
    setup_snapshot_.reset();
    if (accept) {
        if (connectedCheckable()) {
            setConnected(true);
        }
        return;
    }

    for (const auto& state : snapshot.controllers) {
        state.controller->SetNpadStyleIndex(state.type);
        for (std::size_t i = 0; i < state.buttons.size(); ++i) {
            state.controller->SetButtonParam(i, state.buttons[i]);
        }
        for (std::size_t i = 0; i < state.sticks.size(); ++i) {
            state.controller->SetStickParam(i, state.sticks[i]);
        }
        for (std::size_t i = 0; i < state.motions.size(); ++i) {
            state.controller->SetMotionParam(i, state.motions[i]);
        }
        if (state.connected) {
            state.controller->Connect(true);
        } else {
            state.controller->Disconnect();
        }
    }
    emulated_controller = snapshot.active_controller;
    if (preview_ != nullptr) {
        preview_->SetController(emulated_controller);
    }
    controller_type_index_ = snapshot.type_index;
    model_id_ = snapshot.model_id;
    device_index_ = snapshot.device_index;
    connected_ = emulated_controller->IsConnected(true);
    UpdateLayoutFlags();
    UpdateUI();
    UpdateInputDevices();
    if (console_input_) {
        console_input_->setProperty("consoleDocked", snapshot.console_docked);
    }
    emit connectedChanged();
    emit selectionChanged();
}

QString ConfigureInputPlayer::CurrentProfileName() const {
    if (profile_index_ < 0) {
        return QStringLiteral("Default");
    }
    return ResolveProfileName(profile_index_);
}

void ConfigureInputPlayer::CreateProfile() {
    const auto profile_name =
        LimitableInputDialog::GetText(window(), tr("New Profile"), tr("Enter a profile name:"), 1, 30,
                                      LimitableInputDialog::InputLimiter::Filesystem);
    if (profile_name.isEmpty()) {
        return;
    }
    if (!InputProfiles::IsProfileNameValid(profile_name.toStdString())) {
        QMessageBox::critical(window(), tr("Create Input Profile"),
                              tr("The given profile name is not valid!"));
        return;
    }
    ApplyConfiguration();
    if (!profiles->CreateProfile(profile_name.toStdString(), player_index)) {
        QMessageBox::critical(window(), tr("Create Input Profile"),
                              tr("Failed to create the input profile \"%1\"").arg(profile_name));
        UpdateInputProfiles();
        emit RefreshInputProfiles(player_index);
        return;
    }
    emit RefreshInputProfiles(player_index);
    UpdateInputProfiles();
    profile_index_ = static_cast<int>(profileOptions().size()) - 1;
    emit selectionChanged();
}

void ConfigureInputPlayer::DeleteProfile() {
    const QString profile_name = CurrentProfileName();
    if (profile_name.isEmpty() || profile_name == QStringLiteral("Default")) {
        return;
    }
    if (!profiles->DeleteProfile(profile_name.toStdString())) {
        QMessageBox::critical(window(), tr("Delete Input Profile"),
                              tr("Failed to delete the input profile \"%1\"").arg(profile_name));
        UpdateInputProfiles();
        emit RefreshInputProfiles(player_index);
        return;
    }
    emit RefreshInputProfiles(player_index);
    UpdateInputProfiles();
    profile_index_ = 0;
    emit selectionChanged();
}

void ConfigureInputPlayer::LoadProfile() {
    const QString profile_name = CurrentProfileName();
    if (profile_name.isEmpty() || profile_name == QStringLiteral("Default")) {
        return;
    }
    ApplyConfiguration();
    if (!profiles->LoadProfile(profile_name.toStdString(), player_index)) {
        QMessageBox::critical(window(), tr("Load Input Profile"),
                              tr("Failed to load the input profile \"%1\"").arg(profile_name));
        UpdateInputProfiles();
        emit RefreshInputProfiles(player_index);
        return;
    }
    LoadConfiguration();
}

void ConfigureInputPlayer::SaveProfile() {
    static constexpr size_t HANDHELD_INDEX = 8;
    const QString profile_name = CurrentProfileName();
    if (profile_name.isEmpty()) {
        return;
    }
    ApplyConfiguration();
    const bool is_handheld = player_index == 0 && emulated_controller->GetNpadIdType() ==
                                                      Core::HID::NpadIdType::Handheld;
    const auto profile_player_index = is_handheld ? HANDHELD_INDEX : player_index;
    const auto existing_profiles = profiles->GetInputProfileNames();
    const bool exists = std::any_of(existing_profiles.begin(), existing_profiles.end(),
                                    [&](const std::string& name) {
                                        return name == profile_name.toStdString();
                                    });
    if (!exists && !profiles->CreateProfile(profile_name.toStdString(), profile_player_index)) {
        QMessageBox::critical(window(), tr("Save Input Profile"),
                              tr("Failed to save the input profile \"%1\"").arg(profile_name));
        UpdateInputProfiles();
        emit RefreshInputProfiles(player_index);
        return;
    }
    if (!profiles->SaveProfile(profile_name.toStdString(), profile_player_index)) {
        QMessageBox::critical(window(), tr("Save Input Profile"),
                              tr("Failed to save the input profile \"%1\"").arg(profile_name));
        UpdateInputProfiles();
        emit RefreshInputProfiles(player_index);
        return;
    }
}
