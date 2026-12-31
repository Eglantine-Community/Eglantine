// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

SettingsPage {
    id: pageRoot

    spacing: 12

    SettingsCard {
        visible: page.behaviorRows.length > 0
        title: qsTr("Behavior & Startup")

        Repeater {
            model: page.behaviorRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    SettingsCard {
        visible: page.platformRows.length > 0
        title: qsTr("Platform & Migration")

        Repeater {
            model: page.platformRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    SettingsCard {
        visible: page.canReset
        title: qsTr("Reset")
        subtitle: qsTr("Resets all global and per-game settings to defaults without deleting game directories, profiles, or input profiles.")
        spacing: 8

        SettingsButton {
            text: qsTr("Reset All Settings")
            onClicked: page.resetDefaults()
        }
    }

    Item {
        width: 1
        height: 12
    }
}
