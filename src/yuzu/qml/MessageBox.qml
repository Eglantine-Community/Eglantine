// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as C

Rectangle {
    id: root

    readonly property var iconStyles: ({
        "information": { glyph: "i", color: "#1f6feb" },
        "warning": { glyph: "!", color: "#d29922" },
        "critical": { glyph: "\u2715", color: "#d32f2f" },
        "question": { glyph: "?", color: "#1f6feb" }
    })
    readonly property var iconStyle: iconStyles[messageBox.iconName]

    readonly property bool hasDetails: messageBox.detailedText.length > 0

    implicitWidth: hasDetails ? 700 : Math.min(560, Math.max(360, bodyText.implicitWidth + 96))
    implicitHeight: layout.implicitHeight + 24
    color: theme.window
    focus: true

    Keys.onEscapePressed: messageBox.escape()
    Keys.onReturnPressed: messageBox.click(messageBox.defaultButton)
    Keys.onEnterPressed: messageBox.click(messageBox.defaultButton)

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: !root.hasDetails
            spacing: 12

            Rectangle {
                objectName: "messageIcon"
                visible: root.iconStyle !== undefined
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                radius: 16
                color: root.iconStyle ? root.iconStyle.color : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: root.iconStyle ? root.iconStyle.glyph : ""
                    color: "white"
                    font.pixelSize: 18
                    font.bold: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    id: bodyText
                    objectName: "messageText"
                    Layout.fillWidth: true
                    Layout.maximumWidth: root.hasDetails ? 620 : 460
                    text: messageBox.text
                    textFormat: messageBox.richText ? Text.RichText : Text.PlainText
                    color: theme.text
                    font.pixelSize: theme.fontSize
                    wrapMode: Text.WordWrap
                    onLinkActivated: function(link) {
                        Qt.openUrlExternally(link);
                    }
                }

                Text {
                    objectName: "messageInformativeText"
                    Layout.fillWidth: true
                    visible: messageBox.informativeText.length > 0
                    text: messageBox.informativeText
                    color: theme.text
                    font.pixelSize: theme.fontSize
                    wrapMode: Text.WordWrap
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 380
            visible: root.hasDetails
            radius: 6
            color: theme.base
            border.width: 1
            border.color: theme.mid

            C.ScrollView {
                anchors.fill: parent
                anchors.margins: 4
                clip: true

                C.TextArea {
                    objectName: "messageDetails"
                    readOnly: true
                    text: messageBox.detailedText
                    color: theme.text
                    selectionColor: theme.highlight
                    selectedTextColor: theme.highlightedText
                    font.pixelSize: theme.fontSize
                    font.family: "monospace"
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    background: null
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            Repeater {
                model: messageBox.buttons

                delegate: SettingsButton {
                    required property var modelData
                    required property int index

                    objectName: modelData.objectName
                    text: modelData.text
                    focus: index === messageBox.defaultButton
                    highlighted: index === messageBox.defaultButton
                    onClicked: messageBox.click(index)
                }
            }
        }
    }
}
