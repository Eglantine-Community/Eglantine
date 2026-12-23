// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

SettingsPage {
    id: pageRoot

    spacing: 10

    SettingsCard {
        title: page.playerName
        spacing: 6

        RowLayout {
            width: parent.width
            spacing: 8

            SettingsCheckBox {
                visible: page.connectedCheckable
                Layout.preferredWidth: 150
                Layout.maximumWidth: 150
                text: qsTr("Connect Controller")
                checked: page.connected
                onToggled: page.setConnected(checked)
            }

            Text {
                visible: !page.connectedCheckable
                Layout.preferredWidth: 150
                Layout.maximumWidth: 150
                text: qsTr("Connect Controller")
                color: theme.text
                font.pixelSize: theme.fontSize
            }

            Text {
                text: qsTr("Controller Type:")
                color: theme.text
                font.pixelSize: theme.fontSize
            }

            SettingsComboBox {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                options: page.controllerTypes
                currentIndex: page.controllerTypeIndex
                onActivated: function(index) {
                    page.setControllerType(index);
                }
            }

            Text {
                text: qsTr("Input Device:")
                color: theme.text
                font.pixelSize: theme.fontSize
            }

            SettingsComboBox {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                options: page.devices
                currentIndex: page.deviceIndex
                onPopupAboutToOpen: page.refreshDevices()
                onActivated: function(index) {
                    page.activateDevice(index);
                }
            }
        }

        RowLayout {
            width: parent.width
            spacing: 6

            Text {
                text: qsTr("Profile:")
                color: theme.text
                font.pixelSize: theme.fontSize
            }

            SettingsComboBox {
                Layout.preferredWidth: 190
                Layout.maximumWidth: 190
                options: page.profileOptions
                currentIndex: page.profileIndex
                onActivated: function(index) {
                    page.loadProfile(index);
                }
            }

            SettingsButton {
                text: qsTr("Save")
                onClicked: page.saveProfile()
            }

            SettingsButton {
                text: qsTr("New")
                onClicked: page.newProfile()
            }

            SettingsButton {
                text: qsTr("Delete")
                onClicked: page.deleteProfile()
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
            }
        }
    }

    RowLayout {
        width: parent.width
        spacing: 10

        Item {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            implicitHeight: leftColumn.implicitHeight

            Column {
                id: leftColumn

                width: parent.width
                spacing: 10

                SettingsCard {
                    width: parent.width
                    title: qsTr("Controller Preview")
                    spacing: 6

                    Image {
                        id: controllerPreview

                        width: parent.width
                        height: 130
                        sourceSize.width: Math.max(1, Math.round(width))
                        sourceSize.height: Math.max(1, Math.round(height))
                        source: "image://controllerPreview/" + page.previewRevision
                        cache: false
                        smooth: true
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        InputBindingButton {
                            visible: page.showMotionLeft
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("Motion 1")
                            text: page.motionTexts.length > 0 ? page.motionTexts[0] : ""
                            onClicked: page.configureMotion(0)
                            onMenuRequested: function(globalX, globalY) {
                                page.showMotionMenu(0, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            visible: page.showMotionRight
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("Motion 2")
                            text: page.motionTexts.length > 1 ? page.motionTexts[1] : ""
                            onClicked: page.configureMotion(1)
                            onMenuRequested: function(globalX, globalY) {
                                page.showMotionMenu(1, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            visible: page.showMousePanning
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("Mouse Panning")
                            text: qsTr("Configure")
                            onClicked: page.openMousePanningDialog()
                        }
                    }
                }

                SettingsCard {
                    width: parent.width
                    title: qsTr("Sticks")
                    spacing: 6

                    GridLayout {
                        width: parent.width
                        columns: 2
                        columnSpacing: 12
                        rowSpacing: 6

                        Repeater {
                            model: page.analogData

                            delegate: Column {
                                id: analogSection

                                required property var modelData
                                required property int index

                                visible: analogSection.index === 0 ? page.showLeftStick
                                                                   : page.showRightStick
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                spacing: 4

                                Text {
                                    text: analogSection.index === 0
                                          ? (page.gameCubeLayout ? qsTr("Control Stick")
                                                                 : qsTr("Left Stick"))
                                          : (page.gameCubeLayout ? qsTr("C-Stick")
                                                                 : qsTr("Right Stick"))
                                    color: theme.text
                                    font.pixelSize: theme.fontSize
                                    font.bold: true
                                }

                                RowLayout {
                                    width: parent.width
                                    spacing: 4

                                    Repeater {
                                        model: 4

                                        delegate: InputBindingButton {
                                            id: directionButton

                                            required property int index

                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            label: directionButton.index === 0 ? qsTr("Up")
                                                   : directionButton.index === 1 ? qsTr("Down")
                                                   : directionButton.index === 2 ? qsTr("Left")
                                                                                  : qsTr("Right")
                                            text: analogSection.modelData.directionTexts[directionButton.index]
                                                  ?? ""
                                            onClicked: page.configureAnalogButton(
                                                analogSection.index, directionButton.index)
                                            onMenuRequested: function(globalX, globalY) {
                                                page.showAnalogMenu(analogSection.index,
                                                                    directionButton.index,
                                                                    globalX, globalY);
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    width: parent.width
                                    spacing: 4

                                    InputBindingButton {
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        label: qsTr("Pressed")
                                        text: page.buttonTexts[analogSection.index === 0 ? 4 : 5] ?? ""
                                        enabled: page.buttonEnabled[analogSection.index === 0 ? 4 : 5] ?? true
                                        onClicked: page.configureButton(
                                            analogSection.index === 0 ? 4 : 5)
                                        onMenuRequested: function(globalX, globalY) {
                                            page.showButtonMenu(
                                                analogSection.index === 0 ? 4 : 5,
                                                globalX, globalY);
                                        }
                                    }

                                    InputBindingButton {
                                        visible: !analogSection.modelData.controllerMode
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        label: qsTr("Modifier")
                                        text: analogSection.modelData.modifierText ?? ""
                                        onClicked: page.configureModifier(analogSection.index)
                                        onMenuRequested: function(globalX, globalY) {
                                            page.showModifierMenu(analogSection.index,
                                                                  globalX, globalY);
                                        }
                                    }
                                }

                                RowLayout {
                                    width: parent.width
                                    spacing: 6
                                    visible: analogSection.modelData.controllerMode

                                    Column {
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        spacing: 0

                                        Text {
                                            text: qsTr("Deadzone: %1%").replace(
                                                      "%1", analogSection.modelData.deadzone ?? 0)
                                            color: theme.disabledText
                                            font.pixelSize: Math.max(9, theme.fontSize - 2)
                                        }

                                        SettingsSlider {
                                            width: parent.width
                                            from: 0
                                            to: 100
                                            value: analogSection.modelData.deadzone ?? 0
                                            onMoved: page.setAnalogDeadzone(analogSection.index,
                                                                            value)
                                        }
                                    }

                                    Column {
                                        Layout.preferredWidth: 88
                                        Layout.maximumWidth: 88
                                        spacing: 0

                                        Text {
                                            text: qsTr("Range")
                                            color: theme.disabledText
                                            font.pixelSize: Math.max(9, theme.fontSize - 2)
                                        }

                                        SettingsSpinBox {
                                            width: parent.width
                                            from: 25
                                            to: 150
                                            suffix: "%"
                                            value: analogSection.modelData.range ?? 95
                                            onValueModified: function(newValue) {
                                                page.setAnalogRange(analogSection.index,
                                                                    newValue);
                                            }
                                        }
                                    }
                                }

                                Column {
                                    width: parent.width
                                    spacing: 0
                                    visible: !analogSection.modelData.controllerMode

                                    Text {
                                        text: qsTr("Modifier Range: %1%").replace(
                                                  "%1", analogSection.modelData.modifierRange ?? 50)
                                        color: theme.disabledText
                                        font.pixelSize: Math.max(9, theme.fontSize - 2)
                                    }

                                    SettingsSlider {
                                        width: parent.width
                                        from: 0
                                        to: 100
                                        value: analogSection.modelData.modifierRange ?? 50
                                        onMoved: page.setAnalogModifierRange(
                                            analogSection.index, value)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Item {
            Layout.preferredWidth: 435
            Layout.maximumWidth: 435
            implicitHeight: rightColumn.implicitHeight

            Column {
                id: rightColumn

                width: parent.width
                spacing: 10

                SettingsCard {
                    width: parent.width
                    title: qsTr("Face Buttons & D-Pad")
                    spacing: 5
                    visible: page.showDpad || page.showFaceButtons

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        GridLayout {
                            visible: page.showDpad
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            columns: 2
                            columnSpacing: 4
                            rowSpacing: 4

                            Repeater {
                                model: [
                                    { button: 13, label: qsTr("Up") },
                                    { button: 15, label: qsTr("Down") },
                                    { button: 12, label: qsTr("Left") },
                                    { button: 14, label: qsTr("Right") }
                                ]

                                delegate: InputBindingButton {
                                    id: dpadButton

                                    required property var modelData

                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    label: dpadButton.modelData.label
                                    text: page.buttonTexts[dpadButton.modelData.button] ?? ""
                                    onClicked: page.configureButton(dpadButton.modelData.button)
                                    onMenuRequested: function(globalX, globalY) {
                                        page.showButtonMenu(dpadButton.modelData.button,
                                                            globalX, globalY);
                                    }
                                }
                            }
                        }

                        GridLayout {
                            visible: page.showFaceButtons
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            columns: 2
                            columnSpacing: 4
                            rowSpacing: 4

                            Repeater {
                                model: [
                                    { button: 0, label: qsTr("A") },
                                    { button: 1, label: qsTr("B") },
                                    { button: 2, label: qsTr("X") },
                                    { button: 3, label: qsTr("Y") }
                                ]

                                delegate: InputBindingButton {
                                    id: faceButton

                                    required property var modelData

                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    label: faceButton.modelData.label
                                    text: page.buttonTexts[faceButton.modelData.button] ?? ""
                                    onClicked: page.configureButton(faceButton.modelData.button)
                                    onMenuRequested: function(globalX, globalY) {
                                        page.showButtonMenu(faceButton.modelData.button,
                                                            globalX, globalY);
                                    }
                                }
                            }
                        }
                    }
                }

                SettingsCard {
                    width: parent.width
                    title: qsTr("Shoulder & System Buttons")
                    spacing: 5
                    visible: page.showLeftShoulder || page.showRightShoulder
                             || page.buttonVisible[10] || page.buttonVisible[11]
                             || page.buttonVisible[18]

                    RowLayout {
                        width: parent.width
                        spacing: 4

                        InputBindingButton {
                            visible: page.showLeftShoulder
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("L")
                            text: page.buttonTexts[6] ?? ""
                            enabled: page.buttonEnabled[6] ?? true
                            onClicked: page.configureButton(6)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(6, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            visible: page.showLeftShoulder
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: page.gameCubeLayout ? qsTr("L") : qsTr("ZL")
                            text: page.buttonTexts[8] ?? ""
                            onClicked: page.configureButton(8)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(8, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            visible: (page.showRightShoulder) && (page.buttonVisible[20] ?? false)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("SL")
                            text: page.buttonTexts[20] ?? ""
                            onClicked: page.configureButton(20)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(20, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            visible: (page.showRightShoulder) && (page.buttonVisible[21] ?? false)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("SR")
                            text: page.buttonTexts[21] ?? ""
                            onClicked: page.configureButton(21)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(21, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            visible: (page.showLeftShoulder) && (page.buttonVisible[16] ?? false)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("SL")
                            text: page.buttonTexts[16] ?? ""
                            onClicked: page.configureButton(16)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(16, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            visible: (page.showLeftShoulder) && (page.buttonVisible[17] ?? false)
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("SR")
                            text: page.buttonTexts[17] ?? ""
                            onClicked: page.configureButton(17)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(17, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            visible: page.showRightShoulder
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: page.gameCubeLayout ? qsTr("Z") : qsTr("R")
                            text: page.buttonTexts[7] ?? ""
                            onClicked: page.configureButton(7)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(7, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            visible: page.showRightShoulder
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: page.gameCubeLayout ? qsTr("R") : qsTr("ZR")
                            text: page.buttonTexts[9] ?? ""
                            onClicked: page.configureButton(9)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(9, globalX, globalY);
                            }
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 4

                        InputBindingButton {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: page.gameCubeLayout ? qsTr("Start / Pause") : qsTr("Plus")
                            text: page.buttonTexts[10] ?? ""
                            visible: page.buttonVisible[10] ?? false
                            onClicked: page.configureButton(10)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(10, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("Minus")
                            text: page.buttonTexts[11] ?? ""
                            visible: page.buttonVisible[11] ?? false
                            onClicked: page.configureButton(11)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(11, globalX, globalY);
                            }
                        }

                        InputBindingButton {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: qsTr("Home")
                            text: page.buttonTexts[18] ?? ""
                            enabled: page.buttonEnabled[18] ?? true
                            visible: page.buttonVisible[18] ?? false
                            onClicked: page.configureButton(18)
                            onMenuRequested: function(globalX, globalY) {
                                page.showButtonMenu(18, globalX, globalY);
                            }
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 8

                        Column {
                            visible: page.showLeftShoulder
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: 0

                            Text {
                                text: qsTr("ZL Threshold: %1%").replace("%1", page.zlThreshold)
                                color: theme.disabledText
                                font.pixelSize: Math.max(9, theme.fontSize - 2)
                            }

                            SettingsSlider {
                                width: parent.width
                                from: 0
                                to: 100
                                value: page.zlThreshold
                                onMoved: page.setTriggerThreshold(8, value)
                            }
                        }

                        Column {
                            visible: page.showRightShoulder
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: 0

                            Text {
                                text: qsTr("ZR Threshold: %1%").replace("%1", page.zrThreshold)
                                color: theme.disabledText
                                font.pixelSize: Math.max(9, theme.fontSize - 2)
                            }

                            SettingsSlider {
                                width: parent.width
                                from: 0
                                to: 100
                                value: page.zrThreshold
                                onMoved: page.setTriggerThreshold(9, value)
                            }
                        }
                    }
                }

                ConsoleInputBar {
                    width: parent.width
                    visible: page.consoleInput !== null
                    consoleInput: page.consoleInput
                    playerPage: page
                }
            }
        }
    }

    Item {
        width: 1
        height: 4
    }
}
