// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

SettingsPage {
    spacing: 12

    SettingsCard {
        visible: page.deviceRows.length > 0
        title: qsTr("Output & Devices")

        Repeater {
            model: page.deviceRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    SettingsCard {
        visible: page.playbackRows.length > 0
        title: qsTr("Volume & Latency")

        Repeater {
            model: page.playbackRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    Item {
        width: 1
        height: 12
    }
}
