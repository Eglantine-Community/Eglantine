// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Controls.Basic as C

Rectangle {
    id: root

    color: theme.window

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: 8
        anchors.rightMargin: 0
        contentWidth: width
        contentHeight: card.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        C.ScrollBar.vertical: C.ScrollBar {}

        SettingsCard {
            id: card
            width: flick.width
            title: qsTr("Info")
            spacing: 10

            Rectangle {
                width: 256
                height: 256
                anchors.horizontalCenter: parent.horizontalCenter
                radius: 6
                color: theme.base
                border.width: 1
                border.color: theme.border

                Image {
                    objectName: "gameIcon"
                    anchors.fill: parent
                    anchors.margins: 1
                    source: game.iconSource
                    fillMode: Image.Stretch
                    smooth: true
                    cache: false
                    visible: game.iconSource.length > 0
                }
            }

            Column {
                id: fields
                width: parent.width
                spacing: 6

                Repeater {
                    model: [
                        { label: qsTr("Name"), value: game.gameName, name: "display_name" },
                        { label: qsTr("Title ID"), value: game.titleId, name: "display_title_id" },
                        { label: qsTr("Filename"), value: game.fileName, name: "display_filename" },
                        { label: qsTr("Format"), value: game.format, name: "display_format" },
                        { label: qsTr("Version"), value: game.version, name: "display_version" },
                        { label: qsTr("Size"), value: game.size, name: "display_size" },
                        { label: qsTr("Developer"), value: game.developer, name: "display_developer" }
                    ]

                    delegate: Item {
                        id: entry

                        required property var modelData

                        width: fields.width
                        height: field.implicitHeight

                        Text {
                            id: label
                            width: 70
                            anchors.verticalCenter: parent.verticalCenter
                            text: entry.modelData.label
                            color: theme.text
                            font.pixelSize: theme.fontSize
                        }

                        SettingsTextField {
                            id: field
                            objectName: entry.modelData.name
                            anchors.left: label.right
                            anchors.leftMargin: 8
                            anchors.right: parent.right
                            readOnly: true
                            text: entry.modelData.value
                            cursorPosition: 0
                        }
                    }
                }
            }
        }
    }
}
