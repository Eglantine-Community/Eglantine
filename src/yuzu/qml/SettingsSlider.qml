// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls.Basic as C

C.Slider {
    id: root

    implicitHeight: 26
    implicitWidth: 120

    background: Rectangle {
        x: root.leftPadding
        y: root.topPadding + (root.availableHeight - height) / 2
        width: root.availableWidth
        height: 4
        radius: 2
        color: theme.dark
        border.width: 1
        border.color: theme.border
    }

    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        y: root.topPadding + (root.availableHeight - height) / 2
        width: 12
        height: 12
        radius: 6
        color: theme.highlight
        border.width: 2
        border.color: theme.base
        opacity: root.enabled ? 1 : 0.45
    }
}
