// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    readonly property int rowHeight: Math.max(26, theme.fontSize + 12)
    readonly property bool hasIndicators: {
        for (const entry of popup.entries) {
            if (entry.checkable || entry.icon.length > 0) {
                return true;
            }
        }
        return false;
    }

    function itemFor(index) {
        return repeater.itemAt(index);
    }

    function openCurrent() {
        const item = itemFor(popup.currentIndex);
        if (item) {
            popup.openSubmenu(popup.currentIndex, item.y + column.y, item.height, true);
        }
    }

    implicitWidth: Math.max(180, column.implicitWidth + 2)
    implicitHeight: column.implicitHeight + 10
    color: theme.base
    border.width: 1
    border.color: theme.border
    radius: 6
    focus: true

    Accessible.role: Accessible.PopupMenu

    Keys.onPressed: function(event) {
        const item = itemFor(popup.currentIndex);
        const y = item ? item.y + column.y : 0;
        const h = item ? item.height : root.rowHeight;
        switch (event.key) {
        case Qt.Key_Up:
            popup.moveCurrent(-1);
            break;
        case Qt.Key_Down:
            popup.moveCurrent(1);
            break;
        case Qt.Key_Home:
            popup.currentIndex = -1;
            popup.moveCurrent(1);
            break;
        case Qt.Key_End:
            popup.currentIndex = 0;
            popup.moveCurrent(-1);
            break;
        case Qt.Key_Left:
            popup.stepLeft();
            break;
        case Qt.Key_Right:
            popup.stepRight(y, h);
            break;
        case Qt.Key_Escape:
            popup.closeLevel();
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            if (popup.currentIndex >= 0 && popup.entries[popup.currentIndex].hasSubmenu) {
                root.openCurrent();
            } else {
                popup.activate(popup.currentIndex);
            }
            break;
        default:
            if (!popup.activateMnemonic(event.text)) {
                return;
            }
        }
        event.accepted = true;
    }

    ColumnLayout {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 1
        anchors.topMargin: 5
        spacing: 0

        Repeater {
            id: repeater

            model: popup.entries

            delegate: Item {
                id: entryItem

                required property var modelData
                required property int index

                readonly property bool current: popup.currentIndex === index
                readonly property bool usable: !modelData.separator && modelData.enabled

                Layout.fillWidth: true
                Layout.preferredHeight: modelData.separator ? 9 : root.rowHeight
                implicitWidth: modelData.separator
                               ? 0
                               : (root.hasIndicators ? 30 : 12) + label.implicitWidth
                                 + (modelData.shortcut.length > 0 ? shortcut.implicitWidth + 32 : 0)
                                 + 28

                Accessible.role: modelData.separator ? Accessible.Separator : Accessible.MenuItem
                Accessible.name: modelData.separator ? "" : modelData.text
                Accessible.checkable: !modelData.separator && modelData.checkable
                Accessible.checked: !modelData.separator && modelData.checked

                Rectangle {
                    visible: entryItem.modelData.separator
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    height: 1
                    color: theme.midlight
                }

                Rectangle {
                    visible: !entryItem.modelData.separator && entryItem.current
                             && entryItem.modelData.enabled
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    radius: 4
                    color: theme.highlight
                }

                Item {
                    id: indicator

                    visible: !entryItem.modelData.separator && root.hasIndicators
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16

                    Image {
                        anchors.fill: parent
                        visible: !entryItem.modelData.separator && !entryItem.modelData.checkable
                                 && entryItem.modelData.icon.length > 0
                        source: visible ? entryItem.modelData.icon : ""
                        sourceSize: Qt.size(16, 16)
                        opacity: entryItem.modelData.enabled ? 1 : 0.5
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        visible: !entryItem.modelData.separator && entryItem.modelData.checkable
                        width: 14
                        height: 14
                        radius: entryItem.modelData.radio ? 7 : 3
                        color: "transparent"
                        border.width: 1
                        border.color: entryItem.current ? theme.highlightedText : theme.border

                        Rectangle {
                            anchors.centerIn: parent
                            visible: !entryItem.modelData.separator && entryItem.modelData.checked
                            width: 8
                            height: 8
                            radius: entryItem.modelData.radio ? 4 : 2
                            color: entryItem.current ? theme.highlightedText : theme.highlight
                        }
                    }
                }

                Text {
                    id: label

                    visible: !entryItem.modelData.separator
                    anchors.left: parent.left
                    anchors.leftMargin: root.hasIndicators ? 34 : 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: entryItem.modelData.separator ? "" : entryItem.modelData.text
                    font.pixelSize: theme.fontSize
                    color: !entryItem.usable ? theme.disabledText
                                             : (entryItem.current ? theme.highlightedText
                                                                  : theme.text)
                }

                Text {
                    id: shortcut

                    visible: !entryItem.modelData.separator && entryItem.modelData.shortcut.length > 0
                    anchors.right: arrow.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: entryItem.modelData.separator ? "" : entryItem.modelData.shortcut
                    font.pixelSize: theme.fontSize
                    color: label.color
                    opacity: 0.75
                }

                Text {
                    id: arrow

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    text: !entryItem.modelData.separator && entryItem.modelData.hasSubmenu ? "\u203A" : ""
                    font.pixelSize: theme.fontSize + 2
                    color: label.color
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !entryItem.modelData.separator
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onEntered: popup.hoverEntry(entryItem.index, entryItem.y + column.y,
                                                entryItem.height)
                    onReleased: function(mouse) {
                        if (!containsMouse) {
                            return;
                        }
                        if (entryItem.modelData.hasSubmenu) {
                            popup.openSubmenu(entryItem.index, entryItem.y + column.y,
                                              entryItem.height, false);
                        } else {
                            popup.activate(entryItem.index);
                        }
                    }
                }
            }
        }
    }
}
