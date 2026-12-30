// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as C

Rectangle {
    id: root

    implicitWidth: 480
    implicitHeight: 320
    color: theme.window
    focus: true

    Keys.onEscapePressed: dialog.reject()
    Keys.onReturnPressed: dialog.accept()
    Keys.onEnterPressed: dialog.accept()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: dialog.prompt
            color: theme.text
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: theme.controlRadius
            color: theme.base
            border.width: 1
            border.color: theme.border

            ListView {
                id: list
                objectName: "checklist"
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                model: dialog.items
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                C.ScrollBar.vertical: C.ScrollBar {}

                delegate: SettingsCheckBox {
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 26
                    text: modelData.text
                    checked: modelData.checked
                    onToggled: dialog.setChecked(index, checked)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            SettingsButton {
                objectName: "acceptButton"
                text: dialog.acceptText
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
