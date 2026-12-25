// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as C

SettingsPage {
    id: pageRoot

    maxContentWidth: 0
    spacing: 12

    RowLayout {
        width: parent.width
        spacing: 12

        Item {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            implicitHeight: colorsCard.implicitHeight

            SettingsCard {
                id: colorsCard

                width: parent.width
                spacing: 8
                title: qsTr("Joycon Colors")

                GridLayout {
                    width: parent.width
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: page.playerColors

                        delegate: Rectangle {
                            id: playerTile

                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: playerColumn.implicitHeight + 12
                            radius: 6
                            color: theme.base
                            border.width: 1
                            border.color: theme.border

                            Column {
                                id: playerColumn

                                x: 8
                                y: 6
                                width: parent.width - 16
                                spacing: 4

                                Text {
                                    text: qsTr("Player %1").replace("%1", playerTile.index + 1)
                                    color: theme.text
                                    font.pixelSize: theme.fontSize
                                    font.bold: true
                                }

                                Row {
                                    id: colorRow

                                    width: parent.width
                                    spacing: 4

                                    Repeater {
                                        model: 4

                                        delegate: Column {
                                            id: colorCell

                                            required property int index

                                            width: (colorRow.width - 12) / 4
                                            spacing: 2

                                            Text {
                                                width: parent.width
                                                horizontalAlignment: Text.AlignHCenter
                                                text: colorCell.index === 0 ? qsTr("L Body")
                                                      : colorCell.index === 1 ? qsTr("L Button")
                                                      : colorCell.index === 2 ? qsTr("R Body")
                                                                              : qsTr("R Button")
                                                color: theme.disabledText
                                                font.pixelSize: Math.max(9, theme.fontSize - 2)
                                                elide: Text.ElideRight
                                            }

                                            C.Button {
                                                id: colorButton

                                                width: parent.width
                                                height: 24
                                                padding: 0
                                                text: ""
                                                hoverEnabled: true
                                                onClicked: page.chooseColor(playerTile.index,
                                                                            colorCell.index)

                                                background: Rectangle {
                                                    radius: 4
                                                    color: playerTile.modelData[colorCell.index]
                                                    border.width: 1
                                                    border.color: colorButton.hovered
                                                                  || colorButton.visualFocus
                                                                  ? theme.highlight : theme.border
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.preferredWidth: 430
            Layout.maximumWidth: 430
            Layout.alignment: Qt.AlignTop
            implicitHeight: rightColumn.implicitHeight

            Column {
                id: rightColumn

                width: parent.width
                spacing: 12

                SettingsCard {
                    width: parent.width
                    spacing: 8
                    title: qsTr("Emulated Devices")

                    SettingsCheckBox {
                        width: parent.width
                        text: qsTr("Keyboard")
                        checked: page.options.keyboardEnabled ?? false
                        onToggled: page.setOption("keyboardEnabled", checked)
                    }

                    SettingsCheckBox {
                        width: parent.width
                        text: qsTr("Mouse")
                        checked: page.options.mouseEnabled ?? false
                        onToggled: page.setOption("mouseEnabled", checked)
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        SettingsCheckBox {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Touchscreen")
                            checked: page.options.touchscreenEnabled ?? false
                            onToggled: page.setOption("touchscreenEnabled", checked)
                        }

                        SettingsButton {
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Advanced")
                            enabled: page.options.touchscreenEnabled ?? false
                            onClicked: page.openTouchscreenConfigDialog()
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        SettingsCheckBox {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Debug Controller")
                            checked: page.options.debugEnabled ?? false
                            onToggled: page.setOption("debugEnabled", checked)
                        }

                        SettingsButton {
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Configure")
                            enabled: page.options.debugEnabled ?? false
                            onClicked: page.openDebugControllerDialog()
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        SettingsCheckBox {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Ring Controller")
                            checked: page.options.enableRingController ?? false
                            onToggled: page.setOption("enableRingController", checked)
                        }

                        SettingsButton {
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Configure")
                            enabled: page.options.enableRingController ?? false
                            onClicked: page.openRingControllerDialog()
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        SettingsCheckBox {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Infrared Camera")
                            checked: page.options.enableIrSensor ?? false
                            enabled: page.cameraAvailable
                            onToggled: page.setOption("enableIrSensor", checked)
                        }

                        SettingsButton {
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Configure")
                            enabled: page.cameraAvailable
                            onClicked: page.openCameraDialog()
                        }
                    }
                }

                SettingsCard {
                    width: parent.width
                    spacing: 8
                    title: qsTr("Other")

                    SettingsCheckBox {
                        width: parent.width
                        text: qsTr("Emulate Analog with Keyboard Input")
                        checked: page.options.emulateAnalogKeyboard ?? false
                        onToggled: page.setOption("emulateAnalogKeyboard", checked)
                    }

                    SettingsCheckBox {
                        width: parent.width
                        visible: page.isWindows
                        text: qsTr("Enable XInput 8 player support (disables web applet)")
                        toolTip: qsTr("Requires restarting Eglantine")
                        checked: page.options.enableRawInput ?? false
                        onToggled: page.setOption("enableRawInput", checked)
                    }

                    SettingsCheckBox {
                        width: parent.width
                        text: qsTr("Enable UDP controllers (not needed for motion)")
                        checked: page.options.enableUdpController ?? false
                        onToggled: page.setOption("enableUdpController", checked)
                    }

                    SettingsCheckBox {
                        width: parent.width
                        text: qsTr("Controller navigation")
                        checked: page.options.controllerNavigation ?? false
                        onToggled: page.setOption("controllerNavigation", checked)
                    }

                    SettingsCheckBox {
                        width: parent.width
                        text: qsTr("Enable direct JoyCon driver")
                        toolTip: qsTr("Requires restarting Eglantine")
                        checked: page.options.enableJoyconDriver ?? false
                        onToggled: page.setOption("enableJoyconDriver", checked)
                    }

                    SettingsCheckBox {
                        width: parent.width
                        text: qsTr("Enable direct Pro Controller driver [EXPERIMENTAL]")
                        toolTip: qsTr("Requires restarting Eglantine")
                        checked: page.options.enableProconDriver ?? false
                        onToggled: page.setOption("enableProconDriver", checked)
                    }

                    SettingsCheckBox {
                        width: parent.width
                        text: qsTr("Use random Amiibo ID")
                        toolTip: qsTr("Allows unlimited uses of the same Amiibo in games that would otherwise limit you to one use.")
                        checked: page.options.randomAmiiboId ?? false
                        onToggled: page.setOption("randomAmiiboId", checked)
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Motion / Touch")
                            color: theme.text
                            font.pixelSize: theme.fontSize
                        }

                        SettingsButton {
                            Layout.alignment: Qt.AlignVCenter
                            text: qsTr("Configure")
                            onClicked: page.openMotionTouchConfigDialog()
                        }
                    }

                    SettingsCheckBox {
                        width: parent.width
                        visible: page.isWindows
                        text: qsTr("Disable SDL WGI/XInput (Requires restart)")
                        toolTip: qsTr("Aimed to disable SDL GUIDE button hack: synthetic GUIDE(HOME) event when SELECT(MINUS) + START(PLUS) pressed. May impact Win related trigger/rumble/etc stuff")
                        checked: page.options.disableWgiXinput ?? false
                        onToggled: page.setOption("disableWgiXinput", checked)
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
