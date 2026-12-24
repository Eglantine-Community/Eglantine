// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    implicitWidth: 440
    implicitHeight: 200
    color: theme.window
    focus: true

    Keys.onEscapePressed: dialog.reject()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        Text {
            Layout.fillWidth: true
            Layout.fillHeight: true
            text: qsTr("Linking save data to Ryujinx lets both Ryujinx and Eglantine reference the same save files for your games.\n\nBy selecting \"From Eglantine\", previous save data stored in Ryujinx will be deleted, and vice versa for \"From Ryujinx\".")
            color: theme.text
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            SettingsButton {
                objectName: "fromEdenButton"
                Layout.fillWidth: true
                text: qsTr("From Eglantine")
                onClicked: dialog.fromEden()
            }

            SettingsButton {
                objectName: "fromRyujinxButton"
                Layout.fillWidth: true
                text: qsTr("From Ryujinx")
                onClicked: dialog.fromRyujinx()
            }

            SettingsButton {
                objectName: "cancelButton"
                Layout.fillWidth: true
                text: qsTr("Cancel")
                onClicked: dialog.reject()
            }
        }
    }
}
