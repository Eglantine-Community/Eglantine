// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    readonly property var options: perGameInput.profileOptions.map(name => ({ text: name }))

    color: theme.window

    SettingsPage {
        anchors.fill: parent

        SettingsCard {
            title: qsTr("Input Profiles")
            spacing: 8

            Repeater {
                model: 8

                delegate: RowLayout {
                    id: playerRow

                    required property int index

                    width: parent ? parent.width : 0
                    spacing: 8

                    Text {
                        Layout.preferredWidth: 160
                        text: qsTr("Player %1 profile").arg(playerRow.index + 1)
                        color: theme.text
                        font.pixelSize: theme.fontSize
                    }

                    SettingsComboBox {
                        objectName: "profilePlayer" + (playerRow.index + 1)
                        Layout.fillWidth: true
                        options: root.options
                        currentIndex: perGameInput.selections[playerRow.index]
                        onActivated: function(index) {
                            perGameInput.setSelection(playerRow.index, index);
                        }
                    }
                }
            }
        }

        Item {
            width: 1
            height: 12
        }
    }
}
