// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

SettingsPage {
    spacing: 12

    SettingsCard {
        visible: page.extensionRows.length > 0
        title: qsTr("Vulkan Extensions")

        Repeater {
            model: page.extensionRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    SettingsCard {
        visible: page.unswizzleRows.length > 0
        title: qsTr("GPU Unswizzle")
        subtitle: qsTr("Compute-assisted BCn 3D texture decoding. Disable if you hit driver timeouts or glitches.")

        Repeater {
            model: page.unswizzleRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    SettingsCard {
        visible: page.hackRows.length > 0
        title: qsTr("Hacks")
        subtitle: qsTr("Changing these options from their defaults may cause instability or visual issues.")

        Repeater {
            model: page.hackRows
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
