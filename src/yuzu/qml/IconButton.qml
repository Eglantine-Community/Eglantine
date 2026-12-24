// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls.Basic as C

C.Button {
    id: root

    property string iconName: ""
    property int iconSize: 20
    property string toolTip: ""
    property Item tooltipHost: null

    hoverEnabled: true
    padding: 0
    implicitWidth: iconSize + 22
    implicitHeight: iconSize + 17
    Accessible.name: toolTip.length > 0 ? toolTip : text

    background: Rectangle {
        radius: 8
        color: root.down || root.checked ? theme.mid
                         : (root.hovered ? theme.midlight : theme.button)
        border.width: 1
        border.color: root.hovered || root.visualFocus ? theme.highlight : theme.border
        opacity: root.enabled ? 1 : 0.5
    }

    contentItem: Item {
        Image {
            anchors.centerIn: parent
            width: root.iconSize
            height: root.iconSize
            sourceSize.width: root.iconSize
            sourceSize.height: root.iconSize
            opacity: root.enabled ? 1 : 0.5
            source: root.iconName.length > 0
                    ? "image://themeicon/" + root.iconName + "?color="
                      + encodeURIComponent(String(theme.buttonText)) + "&rev=" + theme.revision
                    : ""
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
