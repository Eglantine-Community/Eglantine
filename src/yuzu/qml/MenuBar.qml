// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: root

    implicitHeight: Math.max(24, theme.fontSize + 12)
    color: theme.window

    Accessible.role: Accessible.MenuBar

    Row {
        id: row

        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        spacing: 0

        Repeater {
            model: menuBar.menus

            delegate: Item {
                id: menuItem

                required property var modelData
                required property int index

                readonly property bool open: menuBar.openIndex === index

                visible: modelData.visible
                width: visible ? title.implicitWidth + 18 : 0
                height: row.height

                Accessible.role: Accessible.MenuItem
                Accessible.name: modelData.text

                function report() {
                    menuBar.setItemGeometry(index, x + row.x, width);
                }

                onXChanged: report()
                onWidthChanged: report()
                Component.onCompleted: report()

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 2
                    anchors.bottomMargin: 2
                    radius: 4
                    color: menuItem.open ? theme.highlight
                                         : (hover.containsMouse ? theme.midlight : "transparent")
                }

                Text {
                    id: title

                    anchors.centerIn: parent
                    text: menuItem.modelData.text
                    font.pixelSize: theme.fontSize
                    color: !menuItem.modelData.enabled ? theme.disabledText
                                                       : (menuItem.open ? theme.highlightedText
                                                                        : theme.windowText)
                }

                MouseArea {
                    id: hover

                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: menuBar.hoverMenu(menuItem.index)
                    onPressed: menuBar.openMenu(menuItem.index, false)
                }
            }
        }
    }
}
