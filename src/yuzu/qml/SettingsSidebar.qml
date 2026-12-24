// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: root

    color: theme.window

    Rectangle {
        anchors.fill: parent
        anchors.margins: 8
        anchors.rightMargin: 0
        radius: 12
        color: theme.alternateBase
    }

    ListView {
        id: list
        objectName: "selectorList"
        anchors.fill: parent
        anchors.margins: 16
        anchors.rightMargin: 8
        spacing: 2
        clip: true
        model: frame.categories
        currentIndex: frame.currentCategory

        onCountChanged: positionViewAtIndex(frame.currentCategory, ListView.Contain)
        keyNavigationEnabled: false
        activeFocusOnTab: true
        boundsBehavior: Flickable.StopAtBounds

        Keys.onUpPressed: frame.selectCategory(Math.max(0, frame.currentCategory - 1))
        Keys.onDownPressed: frame.selectCategory(Math.min(count - 1, frame.currentCategory + 1))

        delegate: Rectangle {
            id: item

            required property string modelData
            required property int index
            readonly property bool current: index === frame.currentCategory

            objectName: "category_" + index
            width: list.width
            height: 32
            radius: 8
            color: current ? theme.highlight
                           : (hover.hovered ? theme.midlight : "transparent")
            border.width: current && list.activeFocus ? 1 : 0
            border.color: theme.highlightedText

            Accessible.role: Accessible.ListItem
            Accessible.name: modelData
            Accessible.selected: current

            Text {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 8
                verticalAlignment: Text.AlignVCenter
                text: item.modelData
                color: item.current ? theme.highlightedText : theme.text
                font.pixelSize: theme.fontSize + 1
                elide: Text.ElideRight
            }

            HoverHandler {
                id: hover
            }

            TapHandler {
                onTapped: {
                    frame.selectCategory(item.index);
                    list.forceActiveFocus();
                }
            }
        }
    }
}
