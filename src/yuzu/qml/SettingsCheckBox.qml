// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls.Basic as C

C.CheckBox {
    id: root

    property string toolTip: ""
    property Item tooltipHost: null
    property color labelColor: theme.text
    property color indicatorBorderColor: theme.controlBorder
    property color indicatorFocusColor: root.checked ? theme.highlightedText : theme.focus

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
        color: root.checked ? (root.enabled ? theme.highlight : theme.disabledText) : theme.base
        border.width: root.visualFocus ? 2 : (theme.border.a > 0 ? 1 : 0)
        border.color: root.visualFocus ? root.indicatorFocusColor
                                       : (root.enabled ? root.indicatorBorderColor : theme.border)
        Text {
            anchors.centerIn: parent
            visible: root.checked
            text: "\u2713"
            color: root.enabled ? theme.highlightedText : theme.base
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
            color: root.enabled ? root.labelColor : theme.disabledText
            font: root.font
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
