// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    color: theme.window

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.topMargin: 4
        anchors.bottomMargin: 4
        radius: 8
        color: theme.alternateBase
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 22
        anchors.rightMargin: 16
        spacing: 8

        Text {
            objectName: "settingsFooterNote"
            Layout.fillWidth: true
            text: frame.footerNote
            color: theme.placeholderText
            font.pixelSize: theme.fontSize
            elide: Text.ElideRight
        }

        SettingsButton {
            objectName: "configureAcceptButton"
            text: qsTr("OK")
            highlighted: true
            onClicked: frame.accept()
        }

        SettingsButton {
            objectName: "configureCancelButton"
            text: qsTr("Cancel")
            onClicked: frame.reject()
        }

        SettingsButton {
            objectName: "configureApplyButton"
            visible: frame.applyVisible
            text: qsTr("Apply")
            onClicked: frame.apply()
        }
    }
}
