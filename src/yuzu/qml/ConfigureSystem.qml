// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

SettingsPage {
    spacing: 12

    SettingsCard {
        title: qsTr("Console")

        Repeater {
            model: page.systemRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }

        Text {
            visible: page.localeWarning.length > 0
            width: parent.width
            text: page.localeWarning
            color: theme.warning
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }
    }

    SettingsCard {
        title: qsTr("Emulation & Speed")

        Repeater {
            model: page.coreRows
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
