// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

SettingsPage {
    spacing: 12

    SettingsCard {
        visible: page.accuracyRows.length > 0
        title: qsTr("Accuracy & Synchronization")

        Repeater {
            model: page.accuracyRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    SettingsCard {
        visible: page.textureRows.length > 0
        title: qsTr("Textures & Filtering")

        Repeater {
            model: page.textureRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    SettingsCard {
        visible: page.videoRows.length > 0
        title: qsTr("Video & Frame Pacing")

        Repeater {
            model: page.videoRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    SettingsCard {
        visible: page.vramRows.length > 0
        title: qsTr("VRAM & Compatibility")

        Repeater {
            model: page.vramRows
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
