// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls.Basic as C

C.AbstractButton {
    id: root

    property string iconSource: ""
    property int iconSize: 18
    property string toolTip: ""
    property Item tooltipHost: null
    property bool flat: true

    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    implicitWidth: 30
    implicitHeight: 30
    Accessible.name: toolTip.length > 0 ? toolTip : text

    background: Rectangle {
        radius: 6
        color: root.down ? theme.mid
             : root.checked ? Qt.rgba(theme.highlight.r, theme.highlight.g, theme.highlight.b, 0.35)
             : root.hovered ? theme.midlight
             : (root.flat ? "transparent" : theme.button)
        border.width: root.visualFocus || (!root.flat && root.hovered) ? 1 : 0
        border.color: theme.highlight
        opacity: root.enabled ? 1 : 0.5
    }

    contentItem: Item {
        Image {
            anchors.centerIn: parent
            visible: root.iconSource.length > 0
            source: root.iconSource
            sourceSize: Qt.size(root.iconSize, root.iconSize)
            width: root.iconSize
            height: root.iconSize
            opacity: root.enabled ? 1 : 0.5
        }
        Text {
            anchors.centerIn: parent
            visible: root.iconSource.length === 0
            text: root.text
            color: theme.buttonText
            font.pixelSize: theme.fontSize
        }
    }

    SettingsToolTip {
        host: root.tooltipHost ? root.tooltipHost : root.parent
        anchorItem: root
        active: root.hovered && root.toolTip.length > 0
        text: root.toolTip
    }
}
