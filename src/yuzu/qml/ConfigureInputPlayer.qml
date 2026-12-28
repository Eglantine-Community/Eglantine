// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as C

SettingsPage {
    id: pageRoot

    spacing: 8

    property int setupStep: -1
    property int setupType: -1
    property int setupModel: -1
    property int setupDevice: -1
    property string setupDeviceKey: ""
    property bool setupDeviceChosen: false
    property bool setupSwitch2: false
    property bool setupStartedScan: false
    property string setupScanState: "idle"
    property string setupTestedText: ""
    property bool setupInputSeen: false
    property int setupHighlightButton: -1
    property bool showBindings: false
    property bool remapMode: false
    property int tuningStick: -1
    property string previewHint: ""
    property int highlightedButton: -1

    readonly property string setupStateName: pageRoot.setupStep < 0 ? "closed" : "step" + pageRoot.setupStep
    readonly property string remapStateName: pageRoot.remapMode ? "active" : "inactive"

    Component.onDestruction: stopSetupScan()

    readonly property real mainHeight: Math.max(pageRoot.tuningStick >= 0 ? 520 : 360, pageRoot.height - 24 - headerRow.height - pageRoot.spacing - topRow.height - (consoleBar.visible ? consoleBar.height : 0) - (consoleBar.visible ? pageRoot.spacing * 2 : pageRoot.spacing))

    function analogAt(index) {
        const list = page.analogData;
        if (index < list.length) {
            return list[index];
        }
        return {
            directionTexts: [],
            modifierText: "",
            controllerMode: true,
            deadzone: 0,
            modifierRange: 50,
            range: 95
        };
    }

    function chooseSetupModel(index) {
        const models = page.setupModels;
        if (index < 0 || index >= models.length)
            return;
        setupModel = index;
        setupType = models[index].typeIndex;
        setupSwitch2 = models[index].family === "switch2";
        setupDevice = -1;
        setupDeviceKey = "";
        setupDeviceChosen = false;
    }

    function updateSetupDevice() {
        const devices = page.devices;
        let match = -1;
        if (setupDeviceKey.length) {
            for (let i = 0; i < devices.length; ++i) {
                if (devices[i].key === setupDeviceKey) {
                    match = i;
                    break;
                }
            }
            if (match < 0) {
                setupDeviceKey = "";
                setupDeviceChosen = false;
            }
        }
        if (match < 0 && setupSwitch2 && !setupDeviceChosen && setupModel >= 0) {
            const kind = page.setupModels[setupModel].kind;
            let count = 0;
            for (let i = 0; i < devices.length; ++i) {
                if (devices[i].kind === kind) {
                    match = i;
                    ++count;
                }
            }
            if (count !== 1)
                match = -1;
            else
                setupDeviceKey = devices[match].key;
        }
        setupDevice = match;
        if (setupSwitch2)
            setupScanState = match >= 0 ? "found" : page.consoleInput && page.consoleInput.sw2Scanning ? "searching" : "idle";
    }

    function stopSetupScan() {
        if (setupStartedScan && page.consoleInput && page.consoleInput.sw2Scanning)
            page.consoleInput.toggleSw2Scan();
        setupStartedScan = false;
    }

    function setupScanProgress() {
        if (!page.consoleInput || !page.consoleInput.sw2Scanning)
            return 0;
        const badge = page.consoleInput.sw2ScannerBadge || "";
        const start = badge.indexOf("(");
        const end = badge.indexOf("s)", start);
        if (start < 0 || end < 0)
            return 4;
        const seconds = Number(badge.slice(start + 1, end));
        if (!isFinite(seconds))
            return 4;
        return Math.max(4, Math.min(100, Math.round((1 - seconds / 45) * 100)));
    }

    function setupGuideSteps() {
        const layout = pageRoot.setupModel >= 0 ? page.previewLayoutFor(page.setupModels[pageRoot.setupModel].typeIndex) : "pro";
        const sw2 = pageRoot.setupSwitch2;
        if (layout === "handheld")
            return [qsTr("The built-in console controls provide input in Handheld mode."), qsTr("Connect a keyboard or external controller if you want to test or override them.")];
        if (layout === "gamecube")
            return sw2 ? [qsTr("Hold SYNC on the wireless GameCube controller for at least one second."), qsTr("Or connect it with a USB adapter, then refresh the device list.")] : [qsTr("Connect the GameCube controller through its USB adapter."), qsTr("Refresh the device list and choose it above.")];
        if (layout === "dual")
            return sw2 ? [qsTr("Hold SYNC on each Joy-Con 2 for at least one second."), qsTr("Use Join / Split Joy-Con 2 to change pairing, then refresh the device list.")] : [qsTr("Pair both Joy-Cons with your computer."), qsTr("Select a combined device if your input backend provides one.")];
        if (layout === "left" || layout === "right")
            return [qsTr("Hold SYNC on the controller and pair it with your computer."), qsTr("Refresh the device list, then select the controller above."), qsTr("For sideways play, check SL and SR in the keybinds panel.")];
        return sw2 ? [qsTr("Hold SYNC on the controller for at least one second, or connect it with a USB data cable."), qsTr("Watch the scanner status, then refresh the device list and choose the controller.")] : [qsTr("Pair the controller using your computer's Bluetooth settings, or connect it with a USB data cable."), qsTr("Refresh the device list and choose the controller above.")];
    }

    function selectSetupDevice(index) {
        if (index < 0 || index >= page.devices.length)
            return;
        setupDevice = index;
        setupDeviceKey = page.devices[index].key;
        setupDeviceChosen = true;
    }

    function noteSetupTest(label) {
        if (label.length > 0 && setupTestedText.indexOf(label) < 0)
            setupTestedText = setupTestedText.length ? setupTestedText + ", " + label : label;
    }

    function resetSetupTest() {
        setupTestedText = "";
        setupInputSeen = false;
        setupHighlightButton = -1;
    }

    Connections {
        target: page
        function onSelectionChanged() {
            if (pageRoot.setupStep === 1)
                pageRoot.updateSetupDevice();
        }
        function onPreviewChanged() {
            if (pageRoot.setupStep === 2)
                pageRoot.setupInputSeen = true;
        }
    }

    Connections {
        target: page.consoleInput
        function onSw2StateChanged() {
            if (!page.consoleInput.sw2Scanning)
                pageRoot.setupStartedScan = false;
            if (pageRoot.setupStep === 1 && pageRoot.setupSwitch2) {
                if (pageRoot.setupDevice >= 0)
                    pageRoot.setupScanState = "found";
                else if (page.consoleInput.sw2Scanning)
                    pageRoot.setupScanState = "searching";
                else
                    pageRoot.setupScanState = "idle";
            }
        }
    }

    function previewTargets() {
        const layout = page.previewLayout;
        let targets = [];
        function button(id, x, y, label, size) {
            targets.push({
                button: id,
                x: x,
                y: y,
                label: label,
                size: size || 24
            });
        }
        function face(x, y, distance, size) {
            button(0, x + distance, y, qsTr("A"), size);
            button(1, x, y + distance, qsTr("B"), size);
            button(2, x, y - distance, qsTr("X"), size);
            button(3, x - distance, y, qsTr("Y"), size);
        }
        function dpad(x, y, distance, size) {
            button(12, x - distance, y, qsTr("D-Pad Left"), size);
            button(13, x, y - distance, qsTr("D-Pad Up"), size);
            button(14, x + distance, y, qsTr("D-Pad Right"), size);
            button(15, x, y + distance, qsTr("D-Pad Down"), size);
        }
        if (layout === "dual") {
            face(65, -65, 20);
            dpad(-65, 12, 20);
            button(4, -65, -65, qsTr("Left Stick Press"), 34);
            button(5, 65, 12, qsTr("Right Stick Press"), 34);
            button(11, -39, -106, qsTr("Minus"));
            button(10, 39, -106, qsTr("Plus"));
            button(18, 50, 60, qsTr("Home"));
            button(19, -52, 63, qsTr("Capture"));
        } else if (layout === "handheld") {
            face(171, -41, 12.8, 12);
            dpad(-171, 8, 12.8, 12);
            button(4, -171, -41, qsTr("Left Stick Press"), 22);
            button(5, 171, 8, qsTr("Right Stick Press"), 22);
            button(11, -155, -67, qsTr("Minus"), 14);
            button(10, 155, -67, qsTr("Plus"), 14);
            button(18, 161, 37, qsTr("Home"), 14);
            button(19, -162, 39, qsTr("Capture"), 14);
            button(6, -182, -74, qsTr("L"), 18);
            button(7, 182, -74, qsTr("R"), 18);
        } else if (layout === "left") {
            dpad(9, 14, 23);
            button(4, 9, -69, qsTr("Left Stick Press"), 34);
            button(11, 39, -118, qsTr("Minus"));
            button(16, 155, -69, qsTr("SL"));
            button(17, 155, 52, qsTr("SR"));
            button(6, -143, -36, qsTr("L"));
            button(8, -140, -68, qsTr("ZL"));
            button(19, 26, 71, qsTr("Capture"));
        } else if (layout === "right") {
            face(-9, -73, 23);
            button(5, -9, 11, qsTr("Right Stick Press"), 34);
            button(10, -40, -118, qsTr("Plus"));
            button(18, -26, 66, qsTr("Home"));
            button(20, -155, 52, qsTr("SL"));
            button(21, -155, -69, qsTr("SR"));
            button(7, 137, -36, qsTr("R"));
            button(9, 140, -68, qsTr("ZR"));
        } else if (layout === "gamecube") {
            button(0, 111, -44, qsTr("A"), 40);
            button(1, 70, -23, qsTr("B"));
            button(2, 151, -53, qsTr("X"));
            button(3, 100, -83, qsTr("Y"));
            dpad(-61, 37, 15);
            button(10, 0, -44, qsTr("Start / Pause"));
            button(8, -132, -119, qsTr("L"), 35);
            button(9, 122, -119, qsTr("R"), 35);
            button(7, 155, -105, qsTr("Z"));
        } else {
            face(105, -56, 31);
            dpad(-61, 0, 20);
            button(4, -111, -55, qsTr("Left Stick Press"), 40);
            button(5, 51, 0, qsTr("Right Stick Press"), 40);
            button(11, -50, -86, qsTr("Minus"));
            button(10, 50, -86, qsTr("Plus"));
            button(18, 29, -56, qsTr("Home"));
            if (page.buttonVisible[19] ?? false)
                button(19, -29, -56, qsTr("Capture"));
        }
        if (layout === "pro" || layout === "handheld") {
            button(8, -210, -120, qsTr("ZL"), 36);
            button(9, 210, -120, qsTr("ZR"), 36);
        }
        if (layout === "pro") {
            button(6, -100, -125, qsTr("L"), 32);
            button(7, 100, -125, qsTr("R"), 32);
        } else if (layout === "dual") {
            button(6, -183, -84, qsTr("L"), 24);
            button(7, 177, -84, qsTr("R"), 24);
            button(8, -180, -113, qsTr("ZL"), 24);
            button(9, 180, -113, qsTr("ZR"), 24);
        }
        return targets;
    }

    RowLayout {
        id: headerRow

        width: parent.width
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: pageRoot.setupStep < 0 ? page.playerName : qsTr("Controller Setup · Step %1 of 3").arg(pageRoot.setupStep + 1)
            color: theme.text
            font.pixelSize: theme.fontSize + 2
            font.bold: true
        }

        Row {
            visible: pageRoot.setupStep >= 0
            spacing: 4

            Repeater {
                model: 3
                delegate: Rectangle {
                    required property int index
                    width: index === pageRoot.setupStep ? 18 : 6
                    height: 6
                    radius: 3
                    color: index <= pageRoot.setupStep ? theme.highlight : theme.mid
                    Behavior on width {
                        NumberAnimation { duration: 180 }
                    }
                    Behavior on color {
                        ColorAnimation { duration: 180 }
                    }
                }
            }
        }

        SettingsButton {
            visible: pageRoot.setupStep < 0
            text: qsTr("Setup Wizard")
            onClicked: {
                const models = page.setupModels;
                let selected = -1;
                for (let i = 0; i < models.length; ++i) {
                    if (models[i].family === "classic" && models[i].typeIndex === page.controllerTypeIndex) {
                        selected = i;
                        break;
                    }
                }
                pageRoot.chooseSetupModel(selected >= 0 ? selected : 0);
                pageRoot.resetSetupTest();
                pageRoot.setupScanState = "idle";
                pageRoot.setupStep = 0;
                page.refreshDevices();
            }
        }

        SettingsButton {
            visible: pageRoot.setupStep < 0
            text: pageRoot.showBindings ? qsTr("Hide Keybinds") : qsTr("Show Keybinds")
            onClicked: {
                pageRoot.showBindings = !pageRoot.showBindings;
                if (!pageRoot.showBindings)
                    pageRoot.remapMode = false;
            }
        }
    }

    Flow {
        id: topRow

        visible: pageRoot.setupStep < 0

        width: parent.width
        spacing: 8

        Item {
            width: topRow.width >= 900 ? 285 : Math.max(200, (topRow.width - topRow.spacing) / 2)
            height: connectCard.implicitHeight

            SettingsCard {
                id: connectCard

                width: parent.width
                title: qsTr("Connect Controller")
                spacing: 4

                RowLayout {
                    width: parent.width
                    spacing: 8

                    SettingsCheckBox {
                        visible: page.connectedCheckable
                        Layout.preferredWidth: 90
                        Layout.maximumWidth: 90
                        text: qsTr("Connected")
                        checked: page.connected
                        onToggled: page.setConnected(checked)
                    }

                    Text {
                        visible: !page.connectedCheckable
                        Layout.preferredWidth: 90
                        Layout.maximumWidth: 90
                        text: qsTr("Connected")
                        color: theme.text
                        font.pixelSize: theme.fontSize
                    }

                    SettingsComboBox {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        options: page.controllerTypes
                        currentIndex: page.controllerTypeIndex
                        onActivated: function (index) {
                            page.setControllerType(index);
                        }
                    }
                }
            }
        }

        Item {
            width: topRow.width >= 900 ? 235 : Math.max(200, (topRow.width - topRow.spacing) / 2)
            height: inputDeviceCard.implicitHeight

            SettingsCard {
                id: inputDeviceCard

                width: parent.width
                title: qsTr("Input Device")
                spacing: 4

                SettingsComboBox {
                    width: parent.width
                    options: page.devices
                    currentIndex: page.deviceIndex
                    onPopupAboutToOpen: page.refreshDevices()
                    onActivated: function (index) {
                        page.activateDevice(index);
                    }
                }
            }
        }

        Item {
            width: topRow.width >= 900 ? topRow.width - 520 - topRow.spacing * 2 : topRow.width
            height: profileCard.implicitHeight

            SettingsCard {
                id: profileCard

                width: parent.width
                title: qsTr("Profile")
                spacing: 4

                RowLayout {
                    width: parent.width
                    spacing: 4

                    SettingsComboBox {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        options: page.profileOptions
                        currentIndex: page.profileIndex
                        onActivated: function (index) {
                            page.loadProfile(index);
                        }
                    }

                    SettingsButton {
                        Layout.preferredWidth: 68
                        text: qsTr("Save")
                        onClicked: page.saveProfile()
                    }

                    SettingsButton {
                        Layout.preferredWidth: 68
                        text: qsTr("New")
                        onClicked: page.newProfile()
                    }

                    SettingsButton {
                        Layout.preferredWidth: 68
                        text: qsTr("Delete")
                        onClicked: page.deleteProfile()
                    }
                }
            }
        }
    }

    SettingsCard {
        width: parent.width
        visible: pageRoot.setupStep >= 0
        title: pageRoot.setupStep === 0 ? qsTr("Choose a controller") : pageRoot.setupStep === 1 ? qsTr("Connect a device") : qsTr("Test your controller")
        spacing: 12
        state: pageRoot.setupStateName

        states: [
            State { name: "closed" },
            State { name: "step0" },
            State { name: "step1" },
            State { name: "step2" }
        ]

        transitions: Transition {
            PropertyAnimation { properties: "opacity"; duration: 180 }
        }

        Text {
            width: parent.width
            text: pageRoot.setupStep === 0 ? qsTr("Choose the controller type to emulate for %1.").arg(page.playerName) : pageRoot.setupStep === 1 ? qsTr("Connect your controller by USB or pair it with your computer, then select it below. Selecting a device replaces the current mappings with its defaults.") : qsTr("Press buttons and move the sticks to check the preview. You can adjust bindings after closing setup.")
            color: theme.text
            font.pixelSize: theme.fontSize
            wrapMode: Text.WordWrap
        }

        Flow {
            width: parent.width
            visible: pageRoot.setupStep === 0
            spacing: 8

            Repeater {
                model: page.setupModels
                delegate: C.Button {
                    id: modelButton
                    required property var modelData
                    required property int index
                    width: Math.max(150, (parent.width - 16) / 3)
                    height: 110
                    padding: 6
                    hoverEnabled: true
                    Accessible.name: modelData.text
                    onClicked: pageRoot.chooseSetupModel(index)
                    background: Rectangle {
                        radius: 8
                        color: modelButton.down ? theme.mid : modelButton.hovered ? theme.midlight : theme.button
                        border.width: pageRoot.setupModel === modelButton.index ? 2 : 1
                        border.color: pageRoot.setupModel === modelButton.index || modelButton.visualFocus ? theme.highlight : theme.mid
                    }
                    contentItem: Column {
                        spacing: 2
                        Image {
                            width: parent.width
                            height: 70
                            sourceSize.width: Math.max(1, Math.round(width))
                            sourceSize.height: Math.max(1, Math.round(height))
                            source: "image://controllerPreview/layout/" + modelButton.modelData.layout
                            cache: false
                            smooth: true
                        }
                        Text {
                            width: parent.width
                            text: modelButton.modelData.text
                            color: theme.buttonText
                            font.pixelSize: theme.fontSize
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                        Text {
                            width: parent.width
                            text: modelButton.modelData.family === "switch2" ? qsTr("Switch 2") : qsTr("Classic")
                            color: theme.disabledText
                            font.pixelSize: Math.max(9, theme.fontSize - 2)
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }
            }
        }

        RowLayout {
            width: parent.width
            visible: pageRoot.setupStep === 1
            spacing: 16

            Rectangle {
                Layout.preferredWidth: 320
                Layout.preferredHeight: 136
                radius: 8
                color: theme.window
                border.width: 1
                border.color: theme.mid

                Image {
                    anchors.fill: parent
                    anchors.margins: 6
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: Math.max(1, Math.round(width))
                    sourceSize.height: Math.max(1, Math.round(height))
                    source: pageRoot.setupModel >= 0 ? "image://controllerPreview/layout/" + page.setupModels[pageRoot.setupModel].layout : ""
                    cache: false
                    smooth: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: pageRoot.setupModel >= 0 ? qsTr("%1 · Pair").arg(page.setupModels[pageRoot.setupModel].text) : ""
                    color: theme.text
                    font.pixelSize: theme.fontSize + 1
                    font.bold: true
                }

                Repeater {
                    model: pageRoot.setupGuideSteps()
                    delegate: RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            radius: 10
                            color: theme.button
                            border.width: 1
                            border.color: theme.highlight

                            Text {
                                anchors.centerIn: parent
                                text: index + 1
                                color: theme.highlight
                                font.pixelSize: Math.max(9, theme.fontSize - 2)
                                font.bold: true
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData
                            color: theme.text
                            font.pixelSize: theme.fontSize
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }

        Rectangle {
            id: scanStatusCard
            width: parent.width
            visible: pageRoot.setupStep === 1 && pageRoot.setupSwitch2 && page.consoleInput !== null && page.consoleInput.sw2Available
            radius: 8
            color: theme.window
            border.width: 1
            border.color: theme.mid
            height: scanLayout.implicitHeight + 20
            state: pageRoot.setupScanState

            states: [
                State {
                    name: "idle"
                    PropertyChanges { target: scanIndicator; color: theme.mid; opacity: 0.6; scale: 1 }
                },
                State {
                    name: "searching"
                    PropertyChanges { target: scanIndicator; color: theme.highlight; opacity: 1; scale: 1.15 }
                },
                State {
                    name: "found"
                    PropertyChanges { target: scanIndicator; color: theme.highlight; opacity: 1; scale: 1.3 }
                }
            ]

            transitions: Transition {
                PropertyAnimation { properties: "color,opacity,scale"; duration: 180 }
            }

            ColumnLayout {
                id: scanLayout
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        id: scanIndicator
                        Layout.preferredWidth: 12
                        Layout.preferredHeight: 12
                        radius: 6
                        color: theme.mid
                    }

                    Text {
                        Layout.fillWidth: true
                        text: pageRoot.setupScanState === "found" ? qsTr("Controller found") : pageRoot.setupScanState === "searching" ? qsTr("Searching for controllers…") : qsTr("No controller found yet")
                        color: theme.text
                        font.pixelSize: theme.fontSize
                        font.bold: true
                    }

                    Text {
                        text: page.consoleInput ? page.consoleInput.sw2ScannerBadge : ""
                        color: theme.disabledText
                        font.pixelSize: Math.max(9, theme.fontSize - 2)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 4
                    radius: 2
                    color: theme.button

                    Rectangle {
                        width: parent.width * (pageRoot.setupScanState === "found" ? 1 : pageRoot.setupScanProgress() / 100)
                        height: parent.height
                        radius: 2
                        color: theme.highlight
                        Behavior on width {
                            NumberAnimation { duration: 200 }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: page.consoleInput !== null && page.consoleInput.sw2StatusText.length > 0
                    text: page.consoleInput ? page.consoleInput.sw2StatusText : ""
                    color: theme.disabledText
                    font.pixelSize: Math.max(9, theme.fontSize - 2)
                    wrapMode: Text.WordWrap
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 8

                    SettingsButton {
                        visible: pageRoot.setupScanState !== "searching"
                        text: qsTr("Find Switch 2 Controllers")
                        onClicked: {
                            if (page.consoleInput.sw2Scanning)
                                pageRoot.setupStartedScan = false;
                            page.consoleInput.toggleSw2Scan();
                            pageRoot.setupStartedScan = true;
                            pageRoot.setupScanState = "searching";
                        }
                    }

                    SettingsButton {
                        visible: pageRoot.setupScanState === "searching"
                        text: qsTr("Stop Searching")
                        onClicked: {
                            pageRoot.stopSetupScan();
                            pageRoot.updateSetupDevice();
                        }
                    }

                    SettingsButton {
                        text: qsTr("Join / Split Joy-Con 2")
                        onClicked: {
                            page.consoleInput.toggleSw2JoinSplit();
                            pageRoot.setupStartedScan = false;
                            page.consoleInput.toggleSw2Scan();
                            pageRoot.setupStartedScan = true;
                            pageRoot.setupScanState = "searching";
                        }
                    }
                }
            }
        }

        RowLayout {
            width: parent.width
            visible: pageRoot.setupStep === 1
            spacing: 8

            SettingsComboBox {
                Layout.fillWidth: true
                options: page.devices
                currentIndex: pageRoot.setupDevice
                placeholder: qsTr("Keep current mappings")
                onActivated: function (index) {
                    pageRoot.selectSetupDevice(index);
                }
            }

            SettingsButton {
                text: qsTr("Refresh Devices")
                onClicked: {
                    page.refreshDevices();
                    pageRoot.updateSetupDevice();
                }
            }
        }

        Column {
            width: parent.width
            visible: pageRoot.setupStep === 1 && pageRoot.setupSwitch2
            spacing: 4

            Repeater {
                model: page.devices
                delegate: Rectangle {
                    width: parent.width
                    height: 28
                    visible: (modelData.kind ?? "").length > 0
                    radius: 6
                    color: pageRoot.setupDeviceKey === modelData.key ? theme.highlight : theme.window
                    border.width: 1
                    border.color: theme.mid

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8

                        Text {
                            Layout.fillWidth: true
                            text: (pageRoot.setupDeviceKey === modelData.key ? qsTr("✓ ") : "• ") + modelData.text
                            color: pageRoot.setupDeviceKey === modelData.key ? theme.highlightedText : theme.text
                            font.pixelSize: theme.fontSize
                            elide: Text.ElideRight
                        }

                        Text {
                            text: pageRoot.setupModel >= 0 && modelData.kind === page.setupModels[pageRoot.setupModel].kind ? qsTr("Match") : ""
                            color: pageRoot.setupDeviceKey === modelData.key ? theme.highlightedText : theme.disabledText
                            font.pixelSize: Math.max(9, theme.fontSize - 2)
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: pageRoot.selectSetupDevice(index)
                    }
                }
            }
        }

        RowLayout {
            width: parent.width
            visible: pageRoot.setupStep === 1
            Text {
                Layout.fillWidth: true
                text: pageRoot.setupSwitch2 && pageRoot.setupModel >= 0 && pageRoot.setupDevice >= 0 && pageRoot.setupDevice < page.devices.length && page.devices[pageRoot.setupDevice].kind === page.setupModels[pageRoot.setupModel].kind ? qsTr("Found: %1").arg(page.devices[pageRoot.setupDevice].text) : qsTr("Choose an input device above, or keep the current mappings.")
                color: theme.disabledText
                font.pixelSize: theme.fontSize
                wrapMode: Text.WordWrap
            }
            SettingsButton {
                text: qsTr("Keep Current Mappings")
                onClicked: {
                    pageRoot.setupDevice = -1;
                    pageRoot.setupDeviceKey = "";
                    pageRoot.setupDeviceChosen = true;
                }
            }
        }

        Item {
            width: parent.width
            height: 240
            visible: pageRoot.setupStep === 2
            readonly property real drawingScale: Math.min(width / 500, height / 330)

            Image {
                anchors.fill: parent
                fillMode: Image.PreserveAspectFit
                sourceSize.width: Math.max(1, Math.round(width))
                sourceSize.height: Math.max(1, Math.round(height))
                source: "image://controllerPreview/" + page.previewRevision
                cache: false
                smooth: true
            }

            Timer {
                id: setupHighlightTimer
                interval: 220
                onTriggered: pageRoot.setupHighlightButton = -1
            }

            Repeater {
                model: pageRoot.setupStep === 2 ? pageRoot.previewTargets() : []
                delegate: C.Button {
                    id: testTarget
                    required property var modelData
                    objectName: "setupTestTarget" + modelData.button
                    x: parent.width / 2 + modelData.x * parent.drawingScale - width / 2
                    y: parent.height / 2 + modelData.y * parent.drawingScale - height / 2
                    width: modelData.size * parent.drawingScale
                    height: width
                    padding: 0
                    Accessible.name: modelData.label
                    onClicked: {
                        pageRoot.setupHighlightButton = testTarget.modelData.button;
                        pageRoot.noteSetupTest(testTarget.modelData.label);
                        setupHighlightTimer.restart();
                    }
                    background: Rectangle {
                        radius: width / 2
                        color: theme.highlight
                        opacity: pageRoot.setupHighlightButton === testTarget.modelData.button ? 0.5 : (testTarget.hovered ? 0.25 : 0)
                        Behavior on opacity {
                            NumberAnimation { duration: 120 }
                        }
                    }
                    contentItem: Item {}
                }
            }
        }

        Text {
            width: parent.width
            visible: pageRoot.setupStep === 2
            text: pageRoot.setupTestedText.length ? qsTr("Responding: %1 — looks good.").arg(pageRoot.setupTestedText) : pageRoot.setupInputSeen ? qsTr("Controller input detected — looks good.") : qsTr("Waiting for the first input…")
            color: pageRoot.setupTestedText.length || pageRoot.setupInputSeen ? theme.text : theme.disabledText
            font.pixelSize: theme.fontSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        RowLayout {
            width: parent.width
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: pageRoot.setupStep === 2 ? qsTr("Changes are temporary until you use this controller.") : qsTr("You can test the selection before using it.")
                color: theme.disabledText
                font.pixelSize: theme.fontSize
                wrapMode: Text.WordWrap
            }

            SettingsButton {
                text: qsTr("Cancel")
                onClicked: {
                    pageRoot.stopSetupScan();
                    page.finishSetupPreview(false);
                    pageRoot.resetSetupTest();
                    pageRoot.setupStep = -1;
                }
            }

            SettingsButton {
                visible: pageRoot.setupStep > 0
                text: qsTr("Back")
                onClicked: {
                    pageRoot.stopSetupScan();
                    pageRoot.resetSetupTest();
                    if (pageRoot.setupStep === 2) {
                        page.finishSetupPreview(false);
                        pageRoot.setupStep = 1;
                        pageRoot.updateSetupDevice();
                    } else {
                        pageRoot.setupStep = 0;
                    }
                }
            }

            SettingsButton {
                enabled: pageRoot.setupType >= 0
                text: pageRoot.setupStep === 0 ? qsTr("Continue") : pageRoot.setupStep === 1 ? qsTr("Test Controller") : qsTr("Use This Controller")
                onClicked: {
                    if (pageRoot.setupStep === 0) {
                        pageRoot.setupStep = 1;
                        pageRoot.updateSetupDevice();
                        if (pageRoot.setupSwitch2 && page.consoleInput && !page.consoleInput.sw2Scanning) {
                            page.consoleInput.toggleSw2Scan();
                            pageRoot.setupStartedScan = true;
                            pageRoot.setupScanState = "searching";
                        }
                    } else if (pageRoot.setupStep === 1) {
                        const selectedDevice = pageRoot.setupDevice;
                        pageRoot.stopSetupScan();
                        pageRoot.resetSetupTest();
                        pageRoot.setupStep = 2;
                        if (!page.beginSetupPreview(pageRoot.setupType, selectedDevice)) {
                            pageRoot.setupStep = 1;
                            pageRoot.setupDevice = -1;
                            pageRoot.updateSetupDevice();
                        }
                    } else {
                        page.finishSetupPreview(true);
                        pageRoot.resetSetupTest();
                        pageRoot.setupStep = -1;
                    }
                }
            }
        }
    }

    RowLayout {
        id: mainRow

        visible: pageRoot.setupStep < 0
        width: parent.width
        height: pageRoot.mainHeight
        spacing: 8

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            Item {
                id: previewStage
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 180
                readonly property real drawingScale: Math.min(1, width / 500, height / 330)

                Image {
                    anchors.fill: parent
                    sourceSize.width: Math.max(1, Math.round(width))
                    sourceSize.height: Math.max(1, Math.round(height))
                    source: "image://controllerPreview/" + page.previewRevision
                    cache: false
                    smooth: true
                }

                Rectangle {
                    id: remapBanner
                    objectName: "remapBanner"
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 6
                    z: 2
                    width: Math.min(parent.width - 16, bannerRow.implicitWidth + 24)
                    height: 30
                    radius: 15
                    color: theme.window
                    border.width: 1
                    border.color: theme.highlight
                    enabled: pageRoot.remapMode
                    state: pageRoot.remapStateName

                    states: [
                        State {
                            name: "active"
                            PropertyChanges { target: remapBanner; opacity: 1 }
                        },
                        State {
                            name: "inactive"
                            PropertyChanges { target: remapBanner; opacity: 0 }
                        }
                    ]

                    transitions: Transition {
                        PropertyAnimation { properties: "opacity"; duration: 160 }
                    }

                    RowLayout {
                        id: bannerRow
                        anchors.centerIn: parent
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 6
                            Layout.preferredHeight: 6
                            radius: 3
                            color: theme.highlight
                        }

                        Text {
                            text: qsTr("Remap mode — pick a button on the controller or in the list")
                            color: theme.text
                            font.pixelSize: theme.fontSize
                            elide: Text.ElideRight
                        }

                        SettingsButton {
                            objectName: "finishRemapButton"
                            text: qsTr("Finish")
                            onClicked: pageRoot.remapMode = false
                        }
                    }
                }

                Repeater {
                    model: pageRoot.previewTargets()
                    delegate: C.Button {
                        id: target
                        required property var modelData
                        objectName: "controllerTarget" + modelData.button
                        x: previewStage.width / 2 + modelData.x * previewStage.drawingScale - width / 2
                        y: previewStage.height / 2 + modelData.y * previewStage.drawingScale - height / 2
                        width: modelData.size * previewStage.drawingScale
                        height: width
                        padding: 0
                        hoverEnabled: true
                        enabled: page.buttonEnabled[modelData.button] ?? true
                        Accessible.name: modelData.label
                        onClicked: {
                            pageRoot.previewHint = modelData.label;
                            if (pageRoot.remapMode)
                                page.configureButton(modelData.button);
                        }
                        onHoveredChanged: pageRoot.previewHint = hovered ? modelData.label + ": " + (page.buttonTexts[modelData.button] ?? "") : ""
                        background: Rectangle {
                            radius: width / 2
                            color: target.hovered || target.visualFocus || pageRoot.highlightedButton === target.modelData.button ? theme.highlight : "transparent"
                            opacity: target.hovered || target.visualFocus || pageRoot.highlightedButton === target.modelData.button ? 0.45 : 0
                            Behavior on opacity {
                                NumberAnimation { duration: 120 }
                            }
                        }
                        contentItem: Item {}
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: pageRoot.previewHint.length ? pageRoot.previewHint : pageRoot.remapMode ? qsTr("Select a control on the controller to remap it.") : qsTr("Press buttons or move the sticks to test your controller.")
                color: theme.disabledText
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.pixelSize: theme.fontSize
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                SettingsButton {
                    visible: page.showLeftStick
                    text: page.gameCubeLayout ? qsTr("Tune Control Stick") : qsTr("Tune Left Stick")
                    onClicked: pageRoot.tuningStick = pageRoot.tuningStick === 0 ? -1 : 0
                }
                SettingsButton {
                    visible: page.showRightStick
                    text: page.gameCubeLayout ? qsTr("Tune C-Stick") : qsTr("Tune Right Stick")
                    onClicked: pageRoot.tuningStick = pageRoot.tuningStick === 1 ? -1 : 1
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                visible: page.playerIndex >= 0 && page.consoleInput !== null && page.consoleInput.inputAdvanced
                spacing: 6

                Text {
                    text: qsTr("Colors")
                    color: theme.text
                    font.pixelSize: theme.fontSize
                }
                Repeater {
                    model: 4
                    delegate: C.Button {
                        id: colorButton
                        required property int index
                        implicitWidth: 26
                        implicitHeight: 26
                        padding: 0
                        Accessible.name: index === 0 ? qsTr("Left body color") : index === 1 ? qsTr("Left button color") : index === 2 ? qsTr("Right body color") : qsTr("Right button color")
                        onClicked: page.consoleInput.inputAdvanced.chooseColor(page.playerIndex, index)
                        background: Rectangle {
                            radius: 5
                            color: page.consoleInput && page.consoleInput.inputAdvanced && page.playerIndex >= 0 ? page.consoleInput.inputAdvanced.playerColors[page.playerIndex][colorButton.index] : theme.button
                            border.color: colorButton.visualFocus || colorButton.hovered ? theme.highlight : theme.mid
                        }
                    }
                }
            }

            SettingsCard {
                Layout.fillWidth: true
                visible: pageRoot.tuningStick >= 0
                title: pageRoot.tuningStick === 0 ? qsTr("Left Stick") : qsTr("Right Stick")

                Text {
                    width: parent.width
                    text: pageRoot.analogAt(pageRoot.tuningStick).controllerMode ? qsTr("Range: %1%").arg(pageRoot.analogAt(pageRoot.tuningStick).range) : qsTr("Modifier range: %1%").arg(pageRoot.analogAt(pageRoot.tuningStick).modifierRange)
                    color: theme.text
                    font.pixelSize: theme.fontSize
                }
                SettingsSlider {
                    width: parent.width
                    from: pageRoot.analogAt(pageRoot.tuningStick).controllerMode ? 25 : 0
                    to: pageRoot.analogAt(pageRoot.tuningStick).controllerMode ? 150 : 100
                    value: pageRoot.analogAt(pageRoot.tuningStick).controllerMode ? pageRoot.analogAt(pageRoot.tuningStick).range : pageRoot.analogAt(pageRoot.tuningStick).modifierRange
                    onMoved: {
                        if (pageRoot.analogAt(pageRoot.tuningStick).controllerMode)
                            page.setAnalogRange(pageRoot.tuningStick, Math.round(value));
                        else
                            page.setAnalogModifierRange(pageRoot.tuningStick, Math.round(value));
                    }
                }
                Text {
                    width: parent.width
                    visible: pageRoot.analogAt(pageRoot.tuningStick).controllerMode
                    text: qsTr("Deadzone: %1%").arg(pageRoot.analogAt(pageRoot.tuningStick).deadzone)
                    color: theme.text
                    font.pixelSize: theme.fontSize
                }
                SettingsSlider {
                    width: parent.width
                    visible: pageRoot.analogAt(pageRoot.tuningStick).controllerMode
                    from: 0
                    to: 100
                    value: pageRoot.analogAt(pageRoot.tuningStick).deadzone
                    onMoved: page.setAnalogDeadzone(pageRoot.tuningStick, Math.round(value))
                }
            }
        }

        Rectangle {
            visible: pageRoot.showBindings
            Layout.preferredWidth: Math.min(320, mainRow.width * 0.45)
            Layout.fillHeight: true
            radius: 8
            color: theme.window
            border.color: theme.mid

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Keybinds · %1").arg(page.playerName)
                        color: theme.text
                        font.pixelSize: theme.fontSize + 1
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    SettingsButton {
                        text: pageRoot.remapMode ? qsTr("Done") : qsTr("Remap")
                        onClicked: pageRoot.remapMode = !pageRoot.remapMode
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: pageRoot.remapMode ? qsTr("Select a binding to change it. Right-click for more options.") : qsTr("Select Remap to edit bindings.")
                    color: theme.disabledText
                    font.pixelSize: theme.fontSize
                    wrapMode: Text.WordWrap
                }
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: bindingColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    C.ScrollBar.vertical: C.ScrollBar {}

                    Column {
                        id: bindingColumn
                        width: parent.width
                        spacing: 8
                        Column {
                            id: leftColumn

                            width: parent.width
                            spacing: 8

                            SettingsCard {
                                width: parent.width
                                title: page.gameCubeLayout ? qsTr("Control Stick") : qsTr("Left Stick")
                                visible: page.showLeftStick
                                spacing: 4

                                GridLayout {
                                    width: parent.width
                                    columns: 2
                                    columnSpacing: 4
                                    rowSpacing: 4

                                    Repeater {
                                        model: [
                                            {
                                                dir: 2,
                                                label: qsTr("Left")
                                            },
                                            {
                                                dir: 0,
                                                label: qsTr("Up")
                                            },
                                            {
                                                dir: 1,
                                                label: qsTr("Down")
                                            },
                                            {
                                                dir: 3,
                                                label: qsTr("Right")
                                            }
                                        ]

                                        delegate: InputBindingButton {
                                            id: leftStickDirection
                                            readOnly: !pageRoot.remapMode

                                            required property var modelData

                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            label: leftStickDirection.modelData.label
                                            text: pageRoot.analogAt(0).directionTexts[leftStickDirection.modelData.dir] ?? ""
                                            onClicked: page.configureAnalogButton(0, leftStickDirection.modelData.dir)
                                            onMenuRequested: function (globalX, globalY) {
                                                page.showAnalogMenu(0, leftStickDirection.modelData.dir, globalX, globalY);
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    width: parent.width
                                    spacing: 4

                                    InputBindingButton {
                                        readOnly: !pageRoot.remapMode
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        label: qsTr("Pressed")
                                        text: page.buttonTexts[4] ?? ""
                                        enabled: page.buttonEnabled[4] ?? true
                                        onClicked: page.configureButton(4)
                                        onHoveredChanged: pageRoot.highlightedButton = hovered ? 4 : -1
                                        onMenuRequested: function (globalX, globalY) {
                                            page.showButtonMenu(4, globalX, globalY);
                                        }
                                    }

                                    InputBindingButton {
                                        readOnly: !pageRoot.remapMode
                                        visible: !pageRoot.analogAt(0).controllerMode
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        label: qsTr("Modifier")
                                        text: pageRoot.analogAt(0).modifierText ?? ""
                                        onClicked: page.configureModifier(0)
                                        onMenuRequested: function (globalX, globalY) {
                                            page.showModifierMenu(0, globalX, globalY);
                                        }
                                    }

                                    Column {
                                        visible: pageRoot.analogAt(0).controllerMode
                                        Layout.preferredWidth: 84
                                        Layout.maximumWidth: 84
                                        spacing: 0

                                        Text {
                                            text: qsTr("Range")
                                            color: theme.disabledText
                                            font.pixelSize: Math.max(9, theme.fontSize - 2)
                                        }

                                        SettingsSpinBox {
                                            width: parent.width
                                            from: 25
                                            to: 150
                                            suffix: "%"
                                            value: pageRoot.analogAt(0).range ?? 95
                                            onValueModified: function (newValue) {
                                                page.setAnalogRange(0, newValue);
                                            }
                                        }
                                    }
                                }

                                Column {
                                    width: parent.width
                                    spacing: 0
                                    visible: pageRoot.analogAt(0).controllerMode

                                    Text {
                                        text: qsTr("Deadzone: %1%").replace("%1", pageRoot.analogAt(0).deadzone ?? 0)
                                        color: theme.disabledText
                                        font.pixelSize: Math.max(9, theme.fontSize - 2)
                                    }

                                    SettingsSlider {
                                        width: parent.width
                                        from: 0
                                        to: 100
                                        value: pageRoot.analogAt(0).deadzone ?? 0
                                        onMoved: page.setAnalogDeadzone(0, value)
                                    }
                                }

                                Column {
                                    width: parent.width
                                    spacing: 0
                                    visible: !pageRoot.analogAt(0).controllerMode

                                    Text {
                                        text: qsTr("Modifier Range: %1%").replace("%1", pageRoot.analogAt(0).modifierRange ?? 50)
                                        color: theme.disabledText
                                        font.pixelSize: Math.max(9, theme.fontSize - 2)
                                    }

                                    SettingsSlider {
                                        width: parent.width
                                        from: 0
                                        to: 100
                                        value: pageRoot.analogAt(0).modifierRange ?? 50
                                        onMoved: page.setAnalogModifierRange(0, value)
                                    }
                                }
                            }

                            SettingsCard {
                                width: parent.width
                                title: qsTr("D-Pad")
                                spacing: 4
                                visible: page.showDpad

                                GridLayout {
                                    width: parent.width
                                    columns: 2
                                    columnSpacing: 4
                                    rowSpacing: 4

                                    Repeater {
                                        model: [
                                            {
                                                button: 12,
                                                label: qsTr("Left")
                                            },
                                            {
                                                button: 13,
                                                label: qsTr("Up")
                                            },
                                            {
                                                button: 15,
                                                label: qsTr("Down")
                                            },
                                            {
                                                button: 14,
                                                label: qsTr("Right")
                                            }
                                        ]

                                        delegate: InputBindingButton {
                                            id: dpadButton
                                            readOnly: !pageRoot.remapMode

                                            required property var modelData

                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            label: dpadButton.modelData.label
                                            text: page.buttonTexts[dpadButton.modelData.button] ?? ""
                                            onClicked: page.configureButton(dpadButton.modelData.button)
                                            onHoveredChanged: pageRoot.highlightedButton = hovered ? dpadButton.modelData.button : -1
                                            onMenuRequested: function (globalX, globalY) {
                                                page.showButtonMenu(dpadButton.modelData.button, globalX, globalY);
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        SettingsCard {
                            width: parent.width
                            title: qsTr("Shoulder Buttons")
                            GridLayout {
                                columns: 2
                                width: parent.width
                                columnSpacing: 4
                                rowSpacing: 4

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.buttonVisible[17] ?? false
                                    Layout.fillWidth: true
                                    label: qsTr("SR")
                                    text: page.buttonTexts[17] ?? ""
                                    onClicked: page.configureButton(17)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 17 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(17, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.buttonVisible[16] ?? false
                                    Layout.fillWidth: true
                                    label: qsTr("SL")
                                    text: page.buttonTexts[16] ?? ""
                                    onClicked: page.configureButton(16)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 16 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(16, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.showLeftShoulder
                                    Layout.fillWidth: true
                                    label: page.gameCubeLayout ? qsTr("L") : qsTr("ZL")
                                    text: page.buttonTexts[8] ?? ""
                                    sliderVisible: visible
                                    sliderValue: page.zlThreshold
                                    onClicked: page.configureButton(8)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 8 : -1
                                    onSliderMoved: page.setTriggerThreshold(8, value)
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(8, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.showLeftShoulder
                                    Layout.fillWidth: true
                                    label: qsTr("L")
                                    text: page.buttonTexts[6] ?? ""
                                    enabled: page.buttonEnabled[6] ?? true
                                    onClicked: page.configureButton(6)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 6 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(6, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.buttonVisible[11] ?? false
                                    Layout.fillWidth: true
                                    label: qsTr("Minus")
                                    text: page.buttonTexts[11] ?? ""
                                    onClicked: page.configureButton(11)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 11 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(11, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.buttonVisible[10] ?? false
                                    Layout.fillWidth: true
                                    label: page.gameCubeLayout ? qsTr("Start / Pause") : qsTr("Plus")
                                    text: page.buttonTexts[10] ?? ""
                                    onClicked: page.configureButton(10)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 10 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(10, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.showRightShoulder
                                    Layout.fillWidth: true
                                    label: page.gameCubeLayout ? qsTr("Z") : qsTr("R")
                                    text: page.buttonTexts[7] ?? ""
                                    onClicked: page.configureButton(7)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 7 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(7, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.showRightShoulder
                                    Layout.fillWidth: true
                                    label: page.gameCubeLayout ? qsTr("R") : qsTr("ZR")
                                    text: page.buttonTexts[9] ?? ""
                                    sliderVisible: visible
                                    sliderValue: page.zrThreshold
                                    onClicked: page.configureButton(9)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 9 : -1
                                    onSliderMoved: page.setTriggerThreshold(9, value)
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(9, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.buttonVisible[21] ?? false
                                    Layout.fillWidth: true
                                    label: qsTr("SR")
                                    text: page.buttonTexts[21] ?? ""
                                    onClicked: page.configureButton(21)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 21 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(21, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.buttonVisible[20] ?? false
                                    Layout.fillWidth: true
                                    label: qsTr("SL")
                                    text: page.buttonTexts[20] ?? ""
                                    onClicked: page.configureButton(20)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 20 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(20, globalX, globalY);
                                    }
                                }
                            }
                        }
                        Column {
                            id: rightColumn

                            width: parent.width
                            spacing: 8

                            SettingsCard {
                                width: parent.width
                                title: qsTr("Face Buttons")
                                spacing: 4
                                visible: page.showFaceButtons

                                GridLayout {
                                    width: parent.width
                                    columns: 2
                                    columnSpacing: 4
                                    rowSpacing: 4

                                    Repeater {
                                        model: [
                                            {
                                                button: 2,
                                                label: qsTr("X")
                                            },
                                            {
                                                button: 0,
                                                label: qsTr("A")
                                            },
                                            {
                                                button: 3,
                                                label: qsTr("Y")
                                            },
                                            {
                                                button: 1,
                                                label: qsTr("B")
                                            }
                                        ]

                                        delegate: InputBindingButton {
                                            id: faceButton
                                            readOnly: !pageRoot.remapMode

                                            required property var modelData

                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            label: faceButton.modelData.label
                                            text: page.buttonTexts[faceButton.modelData.button] ?? ""
                                            onClicked: page.configureButton(faceButton.modelData.button)
                                            onHoveredChanged: pageRoot.highlightedButton = hovered ? faceButton.modelData.button : -1
                                            onMenuRequested: function (globalX, globalY) {
                                                page.showButtonMenu(faceButton.modelData.button, globalX, globalY);
                                            }
                                        }
                                    }
                                }
                            }

                            SettingsCard {
                                width: parent.width
                                title: page.gameCubeLayout ? qsTr("C-Stick") : qsTr("Right Stick")
                                spacing: 4
                                visible: page.showRightStick

                                GridLayout {
                                    width: parent.width
                                    columns: 2
                                    columnSpacing: 4
                                    rowSpacing: 4

                                    Repeater {
                                        model: [
                                            {
                                                dir: 2,
                                                label: qsTr("Left")
                                            },
                                            {
                                                dir: 0,
                                                label: qsTr("Up")
                                            },
                                            {
                                                dir: 1,
                                                label: qsTr("Down")
                                            },
                                            {
                                                dir: 3,
                                                label: qsTr("Right")
                                            }
                                        ]

                                        delegate: InputBindingButton {
                                            id: rightStickDirection
                                            readOnly: !pageRoot.remapMode

                                            required property var modelData

                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 1
                                            label: rightStickDirection.modelData.label
                                            text: pageRoot.analogAt(1).directionTexts[rightStickDirection.modelData.dir] ?? ""
                                            onClicked: page.configureAnalogButton(1, rightStickDirection.modelData.dir)
                                            onMenuRequested: function (globalX, globalY) {
                                                page.showAnalogMenu(1, rightStickDirection.modelData.dir, globalX, globalY);
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    width: parent.width
                                    spacing: 4

                                    InputBindingButton {
                                        readOnly: !pageRoot.remapMode
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        label: qsTr("Pressed")
                                        text: page.buttonTexts[5] ?? ""
                                        enabled: page.buttonEnabled[5] ?? true
                                        onClicked: page.configureButton(5)
                                        onHoveredChanged: pageRoot.highlightedButton = hovered ? 5 : -1
                                        onMenuRequested: function (globalX, globalY) {
                                            page.showButtonMenu(5, globalX, globalY);
                                        }
                                    }

                                    InputBindingButton {
                                        readOnly: !pageRoot.remapMode
                                        visible: !pageRoot.analogAt(1).controllerMode
                                        Layout.fillWidth: true
                                        Layout.preferredWidth: 1
                                        label: qsTr("Modifier")
                                        text: pageRoot.analogAt(1).modifierText ?? ""
                                        onClicked: page.configureModifier(1)
                                        onMenuRequested: function (globalX, globalY) {
                                            page.showModifierMenu(1, globalX, globalY);
                                        }
                                    }

                                    Column {
                                        visible: pageRoot.analogAt(1).controllerMode
                                        Layout.preferredWidth: 84
                                        Layout.maximumWidth: 84
                                        spacing: 0

                                        Text {
                                            text: qsTr("Range")
                                            color: theme.disabledText
                                            font.pixelSize: Math.max(9, theme.fontSize - 2)
                                        }

                                        SettingsSpinBox {
                                            width: parent.width
                                            from: 25
                                            to: 150
                                            suffix: "%"
                                            value: pageRoot.analogAt(1).range ?? 95
                                            onValueModified: function (newValue) {
                                                page.setAnalogRange(1, newValue);
                                            }
                                        }
                                    }
                                }

                                Column {
                                    width: parent.width
                                    spacing: 0
                                    visible: pageRoot.analogAt(1).controllerMode

                                    Text {
                                        text: qsTr("Deadzone: %1%").replace("%1", pageRoot.analogAt(1).deadzone ?? 0)
                                        color: theme.disabledText
                                        font.pixelSize: Math.max(9, theme.fontSize - 2)
                                    }

                                    SettingsSlider {
                                        width: parent.width
                                        from: 0
                                        to: 100
                                        value: pageRoot.analogAt(1).deadzone ?? 0
                                        onMoved: page.setAnalogDeadzone(1, value)
                                    }
                                }

                                Column {
                                    width: parent.width
                                    spacing: 0
                                    visible: !pageRoot.analogAt(1).controllerMode

                                    Text {
                                        text: qsTr("Modifier Range: %1%").replace("%1", pageRoot.analogAt(1).modifierRange ?? 50)
                                        color: theme.disabledText
                                        font.pixelSize: Math.max(9, theme.fontSize - 2)
                                    }

                                    SettingsSlider {
                                        width: parent.width
                                        from: 0
                                        to: 100
                                        value: pageRoot.analogAt(1).modifierRange ?? 50
                                        onMoved: page.setAnalogModifierRange(1, value)
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.showMousePanning
                                    width: parent.width
                                    label: qsTr("Mouse Panning")
                                    text: qsTr("Configure")
                                    onClicked: page.openMousePanningDialog()
                                }
                            }
                        }
                        SettingsCard {
                            width: parent.width
                            title: qsTr("Motion and System Buttons")
                            visible: page.showMotionLeft || page.showMotionRight || (page.buttonVisible[18] ?? false) || (page.buttonVisible[19] ?? false)
                            GridLayout {
                                columns: 2
                                width: parent.width
                                columnSpacing: 6
                                rowSpacing: 6
                                visible: page.showMotionLeft || page.showMotionRight || (page.buttonVisible[18] ?? false) || (page.buttonVisible[19] ?? false)

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.showMotionLeft
                                    Layout.fillWidth: true
                                    label: qsTr("Motion 1")
                                    text: page.motionTexts.length > 0 ? page.motionTexts[0] : ""
                                    onClicked: page.configureMotion(0)
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showMotionMenu(0, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.showMotionRight
                                    Layout.fillWidth: true
                                    label: qsTr("Motion 2")
                                    text: page.motionTexts.length > 1 ? page.motionTexts[1] : ""
                                    onClicked: page.configureMotion(1)
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showMotionMenu(1, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.buttonVisible[18] ?? false
                                    Layout.fillWidth: true
                                    label: qsTr("Home")
                                    text: page.buttonTexts[18] ?? ""
                                    enabled: page.buttonEnabled[18] ?? true
                                    onClicked: page.configureButton(18)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 18 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(18, globalX, globalY);
                                    }
                                }

                                InputBindingButton {
                                    readOnly: !pageRoot.remapMode
                                    visible: page.buttonVisible[19] ?? false
                                    Layout.fillWidth: true
                                    label: qsTr("Capture")
                                    text: page.buttonTexts[19] ?? ""
                                    enabled: page.buttonEnabled[19] ?? true
                                    onClicked: page.configureButton(19)
                                    onHoveredChanged: pageRoot.highlightedButton = hovered ? 19 : -1
                                    onMenuRequested: function (globalX, globalY) {
                                        page.showButtonMenu(19, globalX, globalY);
                                    }
                                }
                            }
                        }
                        Repeater {
                            model: page.consoleInput && page.consoleInput.hotkeys ? page.consoleInput.hotkeys.hotkeyGroups : []
                            delegate: SettingsCard {
                                id: hotkeyGroup
                                required property var modelData
                                required property int index
                                width: parent.width
                                title: qsTr("Hotkeys · %1").arg(modelData.name)

                                Repeater {
                                    model: hotkeyGroup.modelData.actions
                                    delegate: InputBindingButton {
                                        id: hotkeyBinding
                                        objectName: "controllerHotkey" + hotkeyGroup.index + "_" + index
                                        required property var modelData
                                        required property int index
                                        width: parent.width
                                        readOnly: !pageRoot.remapMode
                                        label: modelData.actionName
                                        text: modelData.controllerHotkey
                                        onClicked: page.consoleInput.hotkeys.configureController(hotkeyGroup.index, index)
                                        onMenuRequested: function (globalX, globalY) {
                                            page.consoleInput.hotkeys.showContextMenu(hotkeyGroup.index, index, 2, Math.round(globalX), Math.round(globalY));
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    SettingsButton {
                        Layout.fillWidth: true
                        text: qsTr("Defaults")
                        enabled: pageRoot.remapMode
                        onClicked: page.RestoreDefaults()
                    }
                    SettingsButton {
                        Layout.fillWidth: true
                        text: qsTr("Clear")
                        enabled: pageRoot.remapMode
                        onClicked: page.ClearAll()
                    }
                }
            }
        }
    }

    ConsoleInputBar {
        id: consoleBar

        width: parent.width
        visible: pageRoot.setupStep < 0 && page.consoleInput !== null
        consoleInput: page.consoleInput
        playerPage: page
    }
}
