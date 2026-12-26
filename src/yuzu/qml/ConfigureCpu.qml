// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

SettingsPage {
    spacing: 12

    SettingsCard {
        visible: page.cpuRows.length > 0
        title: qsTr("CPU")

        Repeater {
            model: page.cpuRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    SettingsCard {
        visible: page.memoryRows.length > 0
        title: qsTr("Clocks & Memory")

        Repeater {
            model: page.memoryRows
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
