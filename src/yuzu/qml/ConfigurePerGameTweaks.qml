// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts

SettingsPage {
    id: pageRoot

    spacing: 12

    SettingsCard {
        visible: page.hasRecommended
        title: qsTr("Recommended Settings")
        spacing: 8

        Text {
            width: parent.width
            text: page.recommendedIntro
            color: theme.text
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        Rectangle {
            width: parent.width
            height: recommendationGrid.implicitHeight + 16
            radius: theme.compactRadius
            color: theme.base
            border.width: 1
            border.color: theme.border

            GridLayout {
                id: recommendationGrid
                objectName: "recommendationGrid"
                x: 12
                y: 8
                width: parent.width - 24
                columns: 4
                columnSpacing: 16
                rowSpacing: 6
                enabled: !page.running

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Setting")
                    color: theme.text
                    font.pixelSize: theme.fontSize
                    font.bold: true
                }

                Text {
                    text: qsTr("Current")
                    color: theme.text
                    font.pixelSize: theme.fontSize
                    font.bold: true
                }

                Item {
                    Layout.preferredWidth: 1
                }

                Text {
                    text: qsTr("Recommended")
                    color: theme.text
                    font.pixelSize: theme.fontSize
                    font.bold: true
                }

                Rectangle {
                    Layout.columnSpan: 4
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: theme.mid
                }

                Repeater {
                    model: page.recommendations

                    delegate: SettingsCheckBox {
                        required property var modelData
                        required property int index

                        Layout.row: index + 2
                        Layout.column: 0
                        Layout.fillWidth: true
                        text: modelData.label
                        checked: modelData.checked
                        enabled: !modelData.alreadySet
                        toolTip: modelData.toolTip
                        tooltipHost: pageRoot
                        onToggled: page.setRecommendationChecked(index, checked)
                    }
                }

                Repeater {
                    model: page.recommendations

                    delegate: Text {
                        required property var modelData
                        required property int index

                        Layout.row: index + 2
                        Layout.column: 1
                        text: modelData.current
                        color: modelData.alreadySet ? theme.disabledText : theme.text
                        font.pixelSize: theme.fontSize
                    }
                }

                Repeater {
                    model: page.recommendations

                    delegate: Text {
                        required property var modelData
                        required property int index

                        Layout.row: index + 2
                        Layout.column: 2
                        text: "\u2192"
                        color: modelData.alreadySet || !modelData.checked ? theme.disabledText
                                                                          : theme.text
                        font.pixelSize: theme.fontSize
                    }
                }

                Repeater {
                    model: page.recommendations

                    delegate: Text {
                        required property var modelData
                        required property int index

                        Layout.row: index + 2
                        Layout.column: 3
                        text: modelData.recommended
                        color: modelData.alreadySet || !modelData.checked ? theme.disabledText
                                                                          : theme.text
                        font.pixelSize: theme.fontSize
                        font.bold: !modelData.alreadySet
                    }
                }
            }
        }

        Text {
            objectName: "recommendedStatus"
            width: parent.width
            visible: page.statusText.length > 0
            text: page.statusText
            color: theme.text
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        Item {
            width: parent.width
            height: 30

            Row {
                spacing: 8

                SettingsButton {
                    objectName: "selectAllButton"
                    text: qsTr("Select All")
                    enabled: !page.running && page.hasChanges
                    onClicked: page.setAllChecked(true)
                }

                SettingsButton {
                    objectName: "selectNoneButton"
                    text: qsTr("Select None")
                    enabled: !page.running && page.hasChanges
                    onClicked: page.setAllChecked(false)
                }
            }

            SettingsButton {
                objectName: "applySelectedButton"
                anchors.right: parent.right
                text: qsTr("Apply Selected")
                enabled: !page.running && page.hasChanges && page.anySelected
                onClicked: page.applySelected()
            }
        }
    }

    SettingsCard {
        visible: page.hasTweaks
        title: qsTr("Game Tweaks")

        Text {
            width: parent.width
            text: qsTr("Options that only affect this game.")
            color: theme.text
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        Repeater {
            model: page.tweakRows
            delegate: SettingRow {
                required property var modelData
                row: modelData
            }
        }
    }

    Item {
        width: 1
        height: 12
    }
}
