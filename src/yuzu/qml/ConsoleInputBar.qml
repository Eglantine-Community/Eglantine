// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

SettingsCard {
    id: root

    property var consoleInput: null
    property var playerPage: null

    width: parent ? parent.width : implicitWidth
    spacing: 0

    RowLayout {
        width: parent.width
        spacing: 6

        Text {
            text: qsTr("Mode")
            color: theme.disabledText
            font.pixelSize: Math.max(9, theme.fontSize - 2)
        }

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

        SettingsCheckBox {
            width: 86
            text: qsTr("Vibration")
            checked: root.consoleInput ? root.consoleInput.vibrationEnabled : false
            onToggled: {
                if (root.consoleInput) {
                    root.consoleInput.vibrationEnabled = checked;
                }
            }
        }

        SettingsButton {
            Layout.preferredWidth: 68
            text: qsTr("Configure")
            onClicked: {
                if (root.consoleInput) {
                    root.consoleInput.openVibrationDialog();
                }
            }
        }

        SettingsCheckBox {
            width: 68
            text: qsTr("Motion")
            checked: root.consoleInput ? root.consoleInput.motionEnabled : false
            onToggled: {
                if (root.consoleInput) {
                    root.consoleInput.motionEnabled = checked;
                }
            }
        }

        SettingsButton {
            Layout.preferredWidth: 68
            text: qsTr("Configure")
            onClicked: {
                if (root.consoleInput) {
                    root.consoleInput.openMotionDialog();
                }
            }
        }

        Text {
            text: qsTr("Connected")
            color: theme.disabledText
            font.pixelSize: Math.max(9, theme.fontSize - 2)
        }

        Row {
            spacing: 2

            Repeater {
                model: 8

                delegate: Item {
                    id: connectedDelegate

                    required property int index

                    width: 20
                    height: 30

                    Column {
                        width: parent.width
                        spacing: 0

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: connectedDelegate.index + 1
                            color: theme.text
                            font.pixelSize: Math.max(9, theme.fontSize - 3)
                        }

                        Item {
                            width: parent.width
                            height: 20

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

        Item {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
        }

        SettingsButton {
            Layout.preferredWidth: 68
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
            Layout.preferredWidth: 64
            text: qsTr("Clear")
            enabled: root.playerPage !== null
            onClicked: {
                if (root.playerPage) {
                    root.playerPage.ClearAll();
                }
            }
        }
    }

    Column {
        width: parent.width
        topPadding: 8
        spacing: 6
        visible: root.consoleInput ? root.consoleInput.sw2Available : false

        Rectangle {
            width: parent.width
            height: 1
            color: theme.mid
            opacity: 0.6
        }

        RowLayout {
            id: switch2StatusRow
            width: parent.width
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: root.consoleInput ? root.consoleInput.sw2StatusText : ""
                color: theme.text
                font.pixelSize: Math.max(10, theme.fontSize - 1)
                elide: Text.ElideRight
            }

            Text {
                text: root.consoleInput ? root.consoleInput.sw2ScannerBadge : ""
                color: theme.disabledText
                font.pixelSize: Math.max(10, theme.fontSize - 1)
            }

            SettingsButton {
                text: root.consoleInput && root.consoleInput.sw2Scanning
                      ? qsTr("Stop Scanning") : qsTr("Start Scanning")
                onClicked: {
                    if (root.consoleInput) {
                        root.consoleInput.toggleSw2Scan();
                    }
                }
            }

            SettingsButton {
                text: qsTr("Join / Split")
                onClicked: {
                    if (root.consoleInput) {
                        root.consoleInput.toggleSw2JoinSplit();
                    }
                }
            }

            SettingsButton {
                text: qsTr("Switch 2 Tuning")
                onClicked: {
                    if (root.consoleInput) {
                        root.consoleInput.openSwitch2ConfigDialog();
                    }
                }
            }
        }

        RowLayout {
            id: switch2MouseRow
            width: parent.width
            spacing: 6

            SettingsCheckBox {
                text: qsTr("Joy-Con 2 Mouse")
                checked: root.consoleInput ? root.consoleInput.sw2MouseEnabled : true
                onToggled: {
                    if (root.consoleInput) {
                        root.consoleInput.sw2MouseEnabled = checked;
                    }
                }
            }

            SettingsComboBox {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                options: [
                    { text: qsTr("Auto: Joy-Con 2 -> PC Fallback") },
                    { text: qsTr("Physical Joy-Con 2 Only") },
                    { text: qsTr("PC Mouse Emulation Only") },
                    { text: qsTr("Off") }
                ]
                currentIndex: root.consoleInput ? root.consoleInput.sw2MouseSource : 0
                onActivated: function(index) {
                    if (root.consoleInput) {
                        root.consoleInput.sw2MouseSource = index;
                    }
                }
            }

            SettingsComboBox {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                options: [
                    { text: qsTr("Auto (Dual / Surface Detect)") },
                    { text: qsTr("Force Right Joy-Con 2") },
                    { text: qsTr("Force Left Joy-Con 2") },
                    { text: qsTr("Swap Left/Right Mouse") },
                    { text: qsTr("Right-Only Hybrid") },
                    { text: qsTr("Off") }
                ]
                currentIndex: root.consoleInput ? root.consoleInput.sw2MouseHand : 0
                onActivated: function(index) {
                    if (root.consoleInput) {
                        root.consoleInput.sw2MouseHand = index;
                    }
                }
            }

            Text {
                text: qsTr("Sens")
                color: theme.disabledText
                font.pixelSize: Math.max(9, theme.fontSize - 2)
            }

            SettingsSlider {
                Layout.preferredWidth: 100
                from: 1
                to: 1000
                stepSize: 1
                value: root.consoleInput ? root.consoleInput.sw2MouseSensitivity : 100
                onMoved: {
                    if (root.consoleInput) {
                        root.consoleInput.sw2MouseSensitivity = Math.round(value);
                    }
                }
            }

            Text {
                Layout.preferredWidth: 40
                text: ((root.consoleInput ? root.consoleInput.sw2MouseSensitivity : 100) / 100.0).toFixed(2) + "x"
                color: theme.text
                font.pixelSize: Math.max(9, theme.fontSize - 2)
            }
        }

        RowLayout {
            id: switch2ButtonsRow
            width: parent.width
            spacing: 6

            readonly property var extraButtonOptions: [
                { text: qsTr("Native Switch 2 Button") },
                { text: qsTr("A") },
                { text: qsTr("B") },
                { text: qsTr("X") },
                { text: qsTr("Y") },
                { text: qsTr("L") },
                { text: qsTr("R") },
                { text: qsTr("ZL") },
                { text: qsTr("ZR") },
                { text: qsTr("Plus (+)") },
                { text: qsTr("Minus (-)") },
                { text: qsTr("Left Stick Click") },
                { text: qsTr("Right Stick Click") },
                { text: qsTr("D-Pad Up") },
                { text: qsTr("D-Pad Down") },
                { text: qsTr("D-Pad Left") },
                { text: qsTr("D-Pad Right") },
                { text: qsTr("SL") },
                { text: qsTr("SR") },
                { text: qsTr("Custom Chord / Macro") },
                { text: qsTr("DJG Trigger") },
                { text: qsTr("Mouse Sensitivity Cycle") },
                { text: qsTr("Right-Only Mouse Overlay") },
                { text: qsTr("L/R Mouse Override Toggle") }
            ]

            Text {
                text: qsTr("GL")
                color: theme.disabledText
                font.pixelSize: Math.max(9, theme.fontSize - 2)
            }

            SettingsComboBox {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                options: switch2ButtonsRow.extraButtonOptions
                currentIndex: root.consoleInput ? root.consoleInput.sw2GlAction : 0
                onActivated: function(index) {
                    if (root.consoleInput) {
                        root.consoleInput.sw2GlAction = index;
                    }
                }
            }

            Text {
                text: qsTr("GR")
                color: theme.disabledText
                font.pixelSize: Math.max(9, theme.fontSize - 2)
            }

            SettingsComboBox {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                options: switch2ButtonsRow.extraButtonOptions
                currentIndex: root.consoleInput ? root.consoleInput.sw2GrAction : 0
                onActivated: function(index) {
                    if (root.consoleInput) {
                        root.consoleInput.sw2GrAction = index;
                    }
                }
            }

            Text {
                text: qsTr("C")
                color: theme.disabledText
                font.pixelSize: Math.max(9, theme.fontSize - 2)
            }

            SettingsComboBox {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                options: switch2ButtonsRow.extraButtonOptions
                currentIndex: root.consoleInput ? root.consoleInput.sw2CAction : 0
                onActivated: function(index) {
                    if (root.consoleInput) {
                        root.consoleInput.sw2CAction = index;
                    }
                }
            }
        }
    }
}
