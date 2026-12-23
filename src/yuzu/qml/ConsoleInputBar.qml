// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

SettingsCard {
    id: root

    property var consoleInput: null
    property var playerPage: null

    width: parent ? parent.width : implicitWidth
    spacing: 8
    title: qsTr("Console")

    RowLayout {
        width: parent.width
        spacing: 12

        Column {
            Layout.alignment: Qt.AlignTop
            spacing: 6

            Text {
                text: qsTr("Console Mode")
                color: theme.disabledText
                font.pixelSize: Math.max(9, theme.fontSize - 2)
            }

            Row {
                spacing: 10

                SettingsRadioButton {
                    text: qsTr("Docked")
                    checked: root.consoleInput ? root.consoleInput.consoleDocked : true
                    enabled: root.consoleInput ? !root.consoleInput.consoleModeLocked : false
                    onClicked: {
                        if (root.consoleInput) {
                            root.consoleInput.consoleDocked = true;
                        }
                    }
                }

                SettingsRadioButton {
                    text: qsTr("Handheld")
                    checked: root.consoleInput ? !root.consoleInput.consoleDocked : false
                    enabled: root.consoleInput ? !root.consoleInput.consoleModeLocked : false
                    onClicked: {
                        if (root.consoleInput) {
                            root.consoleInput.consoleDocked = false;
                        }
                    }
                }
            }
        }

        Column {
            Layout.alignment: Qt.AlignTop
            spacing: 6

            SettingsCheckBox {
                width: 110
                text: qsTr("Vibration")
                checked: root.consoleInput ? root.consoleInput.vibrationEnabled : false
                onToggled: {
                    if (root.consoleInput) {
                        root.consoleInput.vibrationEnabled = checked;
                    }
                }
            }

            SettingsButton {
                text: qsTr("Configure")
                onClicked: {
                    if (root.consoleInput) {
                        root.consoleInput.openVibrationDialog();
                    }
                }
            }
        }

        Column {
            Layout.alignment: Qt.AlignTop
            spacing: 6

            SettingsCheckBox {
                width: 110
                text: qsTr("Motion")
                checked: root.consoleInput ? root.consoleInput.motionEnabled : false
                onToggled: {
                    if (root.consoleInput) {
                        root.consoleInput.motionEnabled = checked;
                    }
                }
            }

            SettingsButton {
                text: qsTr("Configure")
                onClicked: {
                    if (root.consoleInput) {
                        root.consoleInput.openMotionDialog();
                    }
                }
            }
        }

        Column {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            spacing: 4

            Text {
                text: qsTr("Connected Controllers")
                color: theme.disabledText
                font.pixelSize: Math.max(9, theme.fontSize - 2)
            }

            Row {
                spacing: 4

                Repeater {
                    model: 8

                    delegate: Column {
                        id: connectedDelegate

                        required property int index
                        spacing: 0

                        Text {
                            width: 26
                            horizontalAlignment: Text.AlignHCenter
                            text: connectedDelegate.index + 1
                            color: theme.text
                            font.pixelSize: theme.fontSize
                        }

                        Item {
                            width: 26
                            height: 24

                            SettingsCheckBox {
                                anchors.centerIn: parent
                                text: ""
                                checked: root.consoleInput
                                         ? (root.consoleInput.connectedPlayers[connectedDelegate.index]
                                            ?? false)
                                         : false
                                onToggled: {
                                    if (root.consoleInput) {
                                        root.consoleInput.setPlayerConnected(
                                            connectedDelegate.index, checked);
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Column {
            Layout.alignment: Qt.AlignBottom
            spacing: 6

            SettingsButton {
                text: qsTr("Defaults")
                enabled: root.playerPage !== null
                onClicked: {
                    if (root.playerPage) {
                        root.playerPage.RestoreDefaults();
                    }
                    if (root.consoleInput) {
                        root.consoleInput.restoreConsoleDefaults();
                    }
                }
            }

            SettingsButton {
                text: qsTr("Clear")
                enabled: root.playerPage !== null
                onClicked: {
                    if (root.playerPage) {
                        root.playerPage.ClearAll();
                    }
                }
            }
        }
    }
}
