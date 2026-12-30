// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    color: theme.alternateBase

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: theme.spacing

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
