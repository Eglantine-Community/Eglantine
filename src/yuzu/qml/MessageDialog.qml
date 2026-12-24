// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    readonly property int margin: 16
    readonly property int contentWidth: 440
    readonly property bool hasIcon: dialog.iconName.length > 0

    implicitWidth: contentWidth + margin * 2
    implicitHeight: content.implicitHeight + margin * 2
    color: theme.window
    focus: true

    function iconUrl() {
        const tint = dialog.iconColor.length > 0 ? dialog.iconColor : String(theme.highlight);
        return "image://themeicon/" + dialog.iconName + "?color=" + encodeURIComponent(tint);
    }

    Keys.onEscapePressed: dialog.cancel()
    Keys.onReturnPressed: dialog.choose(dialog.defaultButton)
    Keys.onEnterPressed: dialog.choose(dialog.defaultButton)

    ColumnLayout {
        id: content
        x: root.margin
        y: root.margin
        width: root.contentWidth
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            visible: messageText.text.length > 0 || root.hasIcon

            Image {
                objectName: "messageIcon"
                visible: root.hasIcon
                source: root.hasIcon ? root.iconUrl() : ""
                sourceSize.width: 32
                sourceSize.height: 32
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                Layout.alignment: Qt.AlignTop
            }

            Text {
                id: messageText
                objectName: "messageText"
                Layout.preferredWidth: root.contentWidth - (root.hasIcon ? 44 : 0)
                text: dialog.text
                textFormat: Text.AutoText
                wrapMode: Text.WordWrap
                color: theme.text
                font.pixelSize: theme.fontSize
                onLinkActivated: function(link) {
                    Qt.openUrlExternally(link);
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: dialog.hasInput
            spacing: 8

            Text {
                text: dialog.inputLabel
                color: theme.text
                font.pixelSize: theme.fontSize
            }

            SettingsTextField {
                id: inputField
                objectName: "messageInput"
                Layout.fillWidth: true
                echoMode: dialog.passwordInput ? TextInput.Password : TextInput.Normal
                text: dialog.inputText
                focus: dialog.hasInput
                onTextEdited: dialog.inputText = text
                onAccepted: dialog.choose(dialog.defaultButton)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            Repeater {
                model: dialog.buttons

                delegate: SettingsButton {
                    required property string modelData
                    required property int index

                    objectName: "messageButton" + index
                    text: modelData
                    focus: !dialog.hasInput && index === dialog.defaultButton
                    onClicked: dialog.choose(index)
                }
            }
        }
    }
}
