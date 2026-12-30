// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Item {

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: theme.spacing

        Item {
            Layout.fillWidth: true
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
