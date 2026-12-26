// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property bool localizedShown: false

    implicitWidth: 560
    implicitHeight: column.implicitHeight + 36
    color: theme.window
    focus: true

    onImplicitHeightChanged: dialog.fitHeight(implicitHeight)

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
                extraText: qsTr("Remove Icon")
                extraVisible: true
                onExtraClicked: dialog.clearIcon()
            }

            FormLabel {
                text: qsTr("Name")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                SettingsTextField {
                    objectName: "nameField"
                    Layout.fillWidth: true
                    text: dialog.name
                    placeholderText: qsTr("Name shown in the game list")
                    focus: true
                    onTextEdited: dialog.name = text
                }

                IconButton {
                    objectName: "localizedToggle"
                    iconName: "languages"
                    iconSize: 16
                    checkable: true
                    checked: root.localizedShown
                    tooltipHost: root
                    toolTip: dialog.localizedSet > 0
                             ? qsTr("Localized names (%1 set)").arg(dialog.localizedSet)
                             : qsTr("Localized names")
                    onToggled: root.localizedShown = checked
                }
            }

            Item {
                visible: root.localizedShown
                implicitWidth: 1
            }

            GridLayout {
                objectName: "localizedPanel"
                Layout.fillWidth: true
                visible: root.localizedShown
                columns: 2
                columnSpacing: 12
                rowSpacing: 8

                Repeater {
                    model: dialog.localized

                    delegate: FormLabel {
                        required property var modelData
                        required property int index
                        Layout.row: index
                        Layout.column: 0
                        text: modelData.label
                    }
                }

                Repeater {
                    model: dialog.localized

                    delegate: SettingsTextField {
                        required property var modelData
                        required property int index
                        objectName: "localized_" + modelData.tag
                        Layout.row: index
                        Layout.column: 1
                        Layout.fillWidth: true
                        text: modelData.text
                        placeholderText: dialog.name.trim().length > 0 ? dialog.name.trim()
                                                                       : qsTr("Same as Name")
                        onTextEdited: dialog.setLocalized(index, text)
                    }
                }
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
                text: qsTr("Version")
            }

            SettingsTextField {
                objectName: "versionField"
                Layout.fillWidth: true
                text: dialog.version
                placeholderText: qsTr("e.g. 1.2.0")
                onTextEdited: dialog.version = text
            }
        }

        TextEdit {
            objectName: "pathLabel"
            Layout.fillWidth: true
            readOnly: true
            selectByMouse: true
            textFormat: TextEdit.RichText
            wrapMode: TextEdit.Wrap
            text: dialog.pathText
            color: theme.text
            selectionColor: theme.highlight
            selectedTextColor: theme.highlightedText
            font.pixelSize: theme.fontSize
        }

        Text {
            Layout.fillWidth: true
            text: qsTr("Empty fields remove that metadata. The change is written in place; game data is untouched.")
            color: theme.disabledText
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            SettingsButton {
                objectName: "saveButton"
                text: qsTr("Save")
                onClicked: dialog.accept()
            }

            SettingsButton {
                objectName: "cancelButton"
                text: qsTr("Cancel")
                onClicked: dialog.reject()
            }
        }
    }
}
