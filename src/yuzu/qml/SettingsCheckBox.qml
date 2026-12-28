// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls.Basic as C

C.CheckBox {
    id: root

    property string toolTip: ""
    property Item tooltipHost: null

    hoverEnabled: true
    padding: 0
    spacing: 8
    font.pixelSize: theme.fontSize

    indicator: Rectangle {
        implicitWidth: 16
        implicitHeight: 16
        x: root.leftPadding
        y: root.topPadding + (root.availableHeight - height) / 2
        radius: 4
        color: theme.dark
        border.width: root.visualFocus ? 2 : 1
        border.color: !root.enabled ? theme.border
                                    : (root.visualFocus || root.checked ? theme.highlight
                                       : (root.hovered ? theme.borderLight : theme.border))
        Text {
            anchors.centerIn: parent
            visible: root.checked
            text: "\u2713"
            color: root.enabled ? theme.highlight : theme.muted
            font.pixelSize: 12
            font.bold: true
        }
    }

    contentItem: Item {
        implicitHeight: labelText.implicitHeight
        Text {
            id: labelText
            x: root.indicator.width + root.spacing
            width: Math.max(0, root.width - x)
            text: root.text
            color: root.enabled ? theme.text : theme.muted
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
            verticalAlignment: Text.AlignVCenter
        }
    }

    HoverHandler {
        id: hover
    }

    SettingsToolTip {
        host: root.tooltipHost ? root.tooltipHost : root.parent
        anchorItem: root
        active: hover.hovered && root.toolTip.length > 0
        text: root.toolTip
    }
}
