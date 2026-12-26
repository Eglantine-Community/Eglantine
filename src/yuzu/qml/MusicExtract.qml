// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    implicitWidth: 620
    implicitHeight: column.implicitHeight + 44
    color: theme.window
    focus: true

    Keys.onEscapePressed: dialog.reject()
    Keys.onReturnPressed: if (dialog.canExtract) dialog.accept()
    Keys.onEnterPressed: if (dialog.canExtract) dialog.accept()

    component FormLabel: Text {
        color: theme.text
        font.pixelSize: theme.fontSize
        Layout.alignment: Qt.AlignRight | Qt.AlignTop
        Layout.topMargin: 6
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.topMargin: 24
        anchors.bottomMargin: 20
        spacing: 14

        Text {
            Layout.fillWidth: true
            text: qsTr("Only unencrypted formats are supported. NSP files and any format that requires decryption keys can't be used.\n\nExtracted audio is for your personal use only and remains the property of Nintendo. Eglantine does not support or allow its distribution.")
            color: theme.text
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: qsTr("Output folder:")
                color: theme.text
                font.pixelSize: theme.fontSize
            }

            SettingsTextField {
                objectName: "outDirField"
                Layout.fillWidth: true
                text: dialog.outDir
                focus: true
                onTextEdited: dialog.outDir = text
            }

            SettingsButton {
                objectName: "browseButton"
                text: qsTr("Browse...")
                onClicked: dialog.browse()
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 10
            rowSpacing: 8

            FormLabel {
                text: qsTr("Extract:")
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: 12
                rowSpacing: 4

                Repeater {
                    model: dialog.kinds

                    delegate: SettingsCheckBox {
                        required property var modelData
                        required property int index
                        objectName: "kindBox" + index
                        Layout.fillWidth: true
                        text: modelData.text
                        toolTip: modelData.toolTip
                        tooltipHost: root
                        checked: modelData.checked
                        enabled: modelData.enabled
                        onToggled: dialog.setKindChecked(index, checked)
                    }
                }
            }

            FormLabel {
                text: qsTr("Encoding:")
            }

            SettingsComboBox {
                objectName: "encodingCombo"
                Layout.fillWidth: true
                options: dialog.encodings
                currentIndex: dialog.encodingIndex
                toolTip: currentIndex >= 0 ? dialog.encodings[currentIndex].toolTip : ""
                tooltipHost: root
                onActivated: function(index) {
                    dialog.encodingIndex = index;
                }
            }

            FormLabel {
                text: qsTr("Structure:")
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                SettingsRadioButton {
                    objectName: "layoutTree"
                    Layout.fillWidth: true
                    text: qsTr("Sort into category folders (Music, Cutscenes, Title, Segments, Stems), one subfolder per area or scene inside each")
                    checked: !dialog.flatLayout
                    onToggled: if (checked) dialog.flatLayout = false
                }

                SettingsRadioButton {
                    objectName: "layoutFlat"
                    Layout.fillWidth: true
                    text: qsTr("Flat - every track directly in the output folder")
                    checked: dialog.flatLayout
                    onToggled: if (checked) dialog.flatLayout = true
                }
            }

            FormLabel {
                text: qsTr("Cover art:")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    objectName: "coverLabel"
                    Layout.fillWidth: true
                    text: dialog.coverText
                    color: theme.text
                    font.pixelSize: theme.fontSize
                    elide: Text.ElideRight
                }

                SettingsButton {
                    objectName: "coverChooseButton"
                    text: qsTr("Choose...")
                    onClicked: dialog.chooseCover()
                }

                SettingsButton {
                    objectName: "coverResetButton"
                    text: qsTr("Reset")
                    enabled: dialog.coverChosen
                    onClicked: dialog.resetCover()
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Item {
                Layout.fillWidth: true
            }

            SettingsButton {
                objectName: "extractButton"
                text: qsTr("Extract")
                enabled: dialog.canExtract
                onClicked: dialog.accept()
            }

            SettingsButton {
                objectName: "cancelButton"
                text: qsTr("Cancel")
                onClicked: dialog.reject()
            }
        }
    }
}
