// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <array>

#include <QColor>
#include <QVariantList>
#include <QVariantMap>

#include "yuzu/configuration/qml_tab.h"

namespace Core::HID {
class HIDCore;
}

class ConfigureInputAdvanced : public ConfigurationShared::QmlTab {
    Q_OBJECT

    Q_PROPERTY(QVariantList playerColors READ playerColors NOTIFY playerColorsChanged)
    Q_PROPERTY(QVariantMap options READ options NOTIFY optionsChanged)
    Q_PROPERTY(bool cameraAvailable READ cameraAvailable CONSTANT)
    Q_PROPERTY(bool isWindows READ isWindows CONSTANT)
    Q_PROPERTY(bool sw2Available READ sw2Available CONSTANT)
    Q_PROPERTY(QVariantMap sw2Settings READ sw2Settings NOTIFY sw2SettingsChanged)

public:
    explicit ConfigureInputAdvanced(Core::HID::HIDCore& hid_core_, QWidget* parent = nullptr);
    ~ConfigureInputAdvanced() override;

    void ApplyConfiguration() override;
    void SetConfiguration() override {}
    void ReloadSwitch2Controls();

    [[nodiscard]] QVariantList playerColors() const;
    [[nodiscard]] QVariantMap options() const {
        return options_;
    }
    [[nodiscard]] bool cameraAvailable() const;
    [[nodiscard]] bool isWindows() const;
    [[nodiscard]] bool sw2Available() const;
    [[nodiscard]] QVariantMap sw2Settings() const {
        return sw2_settings_;
    }

    Q_INVOKABLE void chooseColor(int player_index, int button_index);
    Q_INVOKABLE void setOption(const QString& key, bool value);
    Q_INVOKABLE void setSw2Int(const QString& key, int value);
    Q_INVOKABLE void setSw2Bool(const QString& key, bool value);
    Q_INVOKABLE void openDebugControllerDialog();
    Q_INVOKABLE void openTouchscreenConfigDialog();
    Q_INVOKABLE void openMotionTouchConfigDialog();
    Q_INVOKABLE void openRingControllerDialog();
    Q_INVOKABLE void openCameraDialog();
    Q_INVOKABLE void openSwitch2ConfigDialog();

signals:
    void CallDebugControllerDialog();
    void CallTouchscreenConfigDialog();
    void CallMotionTouchConfigDialog();
    void CallRingControllerDialog();
    void CallCameraDialog();
    void CallSwitch2ConfigDialog();
    void playerColorsChanged();
    void optionsChanged();
    void sw2SettingsChanged();

private:
    void LoadConfiguration();

    std::array<std::array<QColor, 4>, 8> controllers_colors;
    QVariantMap options_;
    QVariantMap sw2_settings_;

    Core::HID::HIDCore& hid_core;
};
