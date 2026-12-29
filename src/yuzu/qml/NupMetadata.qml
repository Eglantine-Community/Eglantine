// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    implicitWidth: 560
    implicitHeight: column.implicitHeight + 36
    color: theme.window
    focus: true

    Keys.onEscapePressed: dialog.reject()
    Keys.onReturnPressed: dialog.accept()
    Keys.onEnterPressed: dialog.accept()

    component FormLabel: Text {
        color: theme.text
        font.pixelSize: theme.fontSize
        Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        anchors.topMargin: 20
        anchors.bottomMargin: 16
        spacing: 14

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 16
            rowSpacing: 14

            FormLabel {
                Layout.alignment: Qt.AlignLeft | Qt.AlignTop
                text: qsTr("Icon")
            }

            NupIconEditor {
                Layout.fillWidth: true
                tooltipHost: root
                extraText: qsTr("Use Detected")
                extraVisible: dialog.detectedIcon
                extraEnabled: dialog.canReset
                onExtraClicked: dialog.resetIcon()
            }

            FormLabel {
                text: qsTr("Name")
            }

            SettingsTextField {
                objectName: "nameField"
                Layout.fillWidth: true
                text: dialog.name
                placeholderText: qsTr("Name shown in the game list")
                focus: true
                onTextEdited: dialog.name = text
            }

            FormLabel {
                text: qsTr("Publisher")
            }

            SettingsTextField {
                objectName: "publisherField"
                Layout.fillWidth: true
                text: dialog.publisher
                placeholderText: qsTr("Publisher shown in the game list")
                onTextEdited: dialog.publisher = text
            }

            FormLabel {
                Layout.alignment: Qt.AlignLeft | Qt.AlignTop
                text: qsTr("Version")
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                SettingsRadioButton {
                    objectName: "versionAuto"
                    Layout.fillWidth: true
                    text: dialog.versionAutoText
                    checked: !dialog.versionManual
                    onToggled: if (checked) dialog.versionManual = false
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    SettingsRadioButton {
                        objectName: "versionManual"
                        text: qsTr("Set manually:")
                        checked: dialog.versionManual
                        onToggled: {
                            if (checked) {
                                dialog.versionManual = true;
                                versionField.forceActiveFocus();
                            }
                        }
                    }

                    SettingsTextField {
                        id: versionField
                        objectName: "versionField"
                        Layout.fillWidth: true
                        enabled: dialog.versionManual
                        text: dialog.version
                        placeholderText: qsTr("e.g. 1.2.0")
                        onTextEdited: dialog.version = text
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: theme.mid
        }

        TextEdit {
            objectName: "pathsLabel"
            Layout.fillWidth: true
            readOnly: true
            selectByMouse: true
            textFormat: TextEdit.RichText
            wrapMode: TextEdit.Wrap
            text: dialog.pathsText
            color: theme.text
            selectionColor: theme.highlight
            selectedTextColor: theme.highlightedText
            font.pixelSize: theme.fontSize
        }

        Text {
            objectName: "spaceLabel"
            Layout.fillWidth: true
            text: dialog.spaceText
            color: theme.text
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        SettingsCheckBox {
            objectName: "lowStorageCheck"
            Layout.fillWidth: true
            text: qsTr("Low storage: delete the original files as they are packed (cannot be undone)")
            checked: dialog.deleteSources
            onToggled: dialog.deleteSources = checked
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            SettingsButton {
                objectName: "cancelButton"
                text: qsTr("Cancel")
                onClicked: dialog.reject()
            }

            SettingsButton {
                objectName: "convertButton"
                text: qsTr("Convert")
                onClicked: dialog.accept()
            }
        }
    }
}
