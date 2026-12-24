// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: root

    color: theme.window

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: theme.mid
    }

    ListView {
        id: tabs
        objectName: "settingsTabs"
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.right: searchLoader.active ? searchLoader.left : parent.right
        anchors.rightMargin: 8
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        orientation: ListView.Horizontal
        spacing: 2
        clip: true
        model: frame.tabs
        currentIndex: frame.currentTab

        onCountChanged: positionViewAtIndex(frame.currentTab, ListView.Contain)
        keyNavigationEnabled: false
        activeFocusOnTab: true
        boundsBehavior: Flickable.StopAtBounds

        Keys.onLeftPressed: frame.selectTab(Math.max(0, frame.currentTab - 1))
        Keys.onRightPressed: frame.selectTab(Math.min(count - 1, frame.currentTab + 1))

        delegate: Item {
            id: tab

            required property string modelData
            required property int index
            readonly property bool current: index === frame.currentTab

            objectName: "tab_" + index
            width: label.implicitWidth + 28
            height: tabs.height

            Accessible.role: Accessible.PageTab
            Accessible.name: modelData
            Accessible.selected: current

            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 6
                anchors.bottomMargin: 1
                radius: 6
                color: hover.hovered && !tab.current ? theme.alternateBase : "transparent"
                border.width: tab.current && tabs.activeFocus ? 1 : 0
                border.color: theme.highlight
            }

            Text {
                id: label
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 2
                text: tab.modelData
                color: theme.text
                font.pixelSize: theme.fontSize
                font.bold: tab.current
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                height: 3
                radius: 1.5
                visible: tab.current
                color: theme.highlight
            }

            HoverHandler {
                id: hover
            }

            TapHandler {
                onTapped: {
                    frame.selectTab(tab.index);
                    tabs.forceActiveFocus();
                }
            }
        }
    }

    Loader {
        id: searchLoader
        objectName: "settingsSearchField"
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 250
        height: 28
        active: frame.searchVisible
        visible: active
        source: "qrc:/qml/SettingsSearchField.qml"
    }
}
