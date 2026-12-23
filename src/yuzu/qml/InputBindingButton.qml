// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Column {
    id: root

    property string label: ""
    property string text: ""

    signal clicked()
    signal menuRequested(real globalX, real globalY)

    spacing: 2

    Text {
        id: labelText

        width: parent.width
        visible: root.label.length > 0
        text: root.label
        color: theme.disabledText
        font.pixelSize: Math.max(9, theme.fontSize - 2)
        elide: Text.ElideRight
    }

    SettingsButton {
        id: button

        width: parent.width
        text: root.text
        onClicked: root.clicked()

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: function(mouse) {
                const point = mapToGlobal(mouse.x, mouse.y);
                root.menuRequested(point.x, point.y);
            }
        }
    }
}
