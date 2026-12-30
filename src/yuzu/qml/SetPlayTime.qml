// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    implicitWidth: 420
    implicitHeight: 150
    color: theme.window
    focus: true

    Keys.onEscapePressed: dialog.reject()
    Keys.onReturnPressed: okButton.clicked()
    Keys.onEnterPressed: okButton.clicked()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { label: qsTr("Hours:"), field: "hours", maximum: 9999 },
                    { label: qsTr("Minutes:"), field: "minutes", maximum: 59 },
                    { label: qsTr("Seconds:"), field: "seconds", maximum: 59 }
                ]

                delegate: RowLayout {
                    id: fieldRow

                    required property var modelData
                    required property int index

                    spacing: 6

                    Text {
                        text: fieldRow.modelData.label
                        color: theme.text
                        font.pixelSize: theme.fontSize
                        Layout.alignment: Qt.AlignVCenter
                    }

                    SettingsSpinBox {
                        objectName: fieldRow.modelData.field + "SpinBox"
                        Layout.preferredWidth: 90
                        from: 0
                        to: fieldRow.modelData.maximum
                        value: dialog[fieldRow.modelData.field]
                        focus: fieldRow.index === 0
                        onValueModified: function(value) {
                            dialog[fieldRow.modelData.field] = value;
                        }
                    }
                }
            }
        }

        Text {
            objectName: "errorLabel"
            Layout.fillWidth: true
            visible: dialog.error.length > 0
            text: dialog.error
            color: theme.error
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            SettingsButton {
                id: okButton
                objectName: "okButton"
                text: qsTr("OK")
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
