import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    title: "Hyprland settings"
    visible: true
    implicitWidth: 820
    implicitHeight: 768
    color: "transparent"
    onClosed: Qt.quit()

    property var s: ({
        layout: "dwindle",
        gaps_in: 4,
        gaps_out: 4,
        border_size: 2,
        rounding: 10,
        opacity: 0.96,
        inactive_opacity: 0.94,
        blur_size: 4,
        blur_passes: 2,
        blur_enabled: true,
        animations: true,
        preserve_split: true,
        edge_animation: "off",
        tag: 0
    })

    readonly property var layouts: [
        { id: "dwindle", symbol: "[]=", name: "Dwindle" },
        { id: "master", symbol: "|M|", name: "Master" },
        { id: "scrolling", symbol: "---", name: "Scrolling" }
    ]

    readonly property string layoutName: {
        const match = layouts.find(item => item.id === s.layout)
        return match ? match.name : "Dwindle"
    }
    readonly property string workspaceName: s.tag >= 0 ? "Workspace " + (s.tag + 1) : "Hyprland"

    function send(command) {
        if (bridge.running)
            bridge.write(command + "\n")
    }

    function closeWindow() {
        Qt.quit()
    }

    Process {
        id: bridge
        command: ["python", "-u", Quickshell.shellPath("bridge_hypr.py")]
        stdinEnabled: true
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    win.s = JSON.parse(line)
                } catch (e) {
                }
            }
        }
        onExited: Qt.quit()
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 10
        color: Theme.base
        border.color: Theme.line
        border.width: 1

        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onEscapePressed: win.closeWindow()

        Rectangle {
            x: 0
            y: 0
            width: parent.width
            height: 3
            color: Theme.blue
            opacity: 0.9
        }

        Item {
            id: content
            x: 24
            y: 20
            width: parent.width - 48
            height: parent.height - 40

            Item {
                id: header
                width: parent.width
                height: 48

                Rectangle {
                    width: 42
                    height: 42
                    radius: 12
                    color: Theme.surface
                    border.color: Theme.blue
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "󰒓"
                        font.family: Theme.icons
                        font.pixelSize: 25
                        color: Theme.blue
                    }
                }
                Column {
                    x: 56
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Text {
                        text: "Hyprland settings"
                        font.family: Theme.font
                        font.pixelSize: 21
                        font.bold: true
                        color: Theme.text
                    }
                    Text {
                        text: "Live controls · " + win.workspaceName + " · " + win.layoutName
                        font.family: Theme.font
                        font.pixelSize: 13
                        color: Theme.muted
                    }
                }
                Rectangle {
                    id: closeButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    radius: 9
                    color: closeMouse.containsMouse ? Theme.hover : "transparent"
                    border.width: 1
                    border.color: closeMouse.containsMouse ? Theme.red : Theme.line
                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on border.color { ColorAnimation { duration: 110 } }
                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: Theme.icons
                        font.pixelSize: 18
                        color: closeMouse.containsMouse ? Theme.red : Theme.muted
                    }
                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.closeWindow()
                    }
                }
            }

            Rectangle {
                x: 0
                y: 64
                width: parent.width
                height: 1
                color: Theme.line
                opacity: 0.65
            }

            Item {
                id: layoutSection
                y: 80
                width: parent.width
                height: 110

                Text {
                    id: layoutTitle
                    text: "LAYOUT"
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.letterSpacing: 1.4
                    font.bold: true
                    color: Theme.muted
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: layoutTitle.verticalCenter
                    text: win.layoutName
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.cyan
                }
                Grid {
                    id: layoutGrid
                    anchors.top: layoutTitle.bottom
                    anchors.topMargin: 10
                    width: parent.width
                    columns: 3
                    spacing: 8
                    Repeater {
                        model: win.layouts
                        delegate: Rectangle {
                            id: layoutButton
                            required property var modelData
                            required property int index
                            readonly property bool active: win.s.layout === layoutButton.modelData.id
                            width: (layoutGrid.width - layoutGrid.spacing * (layoutGrid.columns - 1)) / layoutGrid.columns
                            height: 42
                            radius: 9
                            color: active ? Theme.blue : hover.containsMouse ? Theme.hover : Theme.surface
                            border.width: 1
                            border.color: active ? Theme.blue : Theme.line
                            Behavior on color { ColorAnimation { duration: 110 } }
                            Behavior on border.color { ColorAnimation { duration: 110 } }
                            Row {
                                anchors.centerIn: parent
                                spacing: 8
                                Text {
                                    text: layoutButton.modelData.symbol
                                    font.family: Theme.font
                                    font.pixelSize: 15
                                    font.bold: true
                                    color: layoutButton.active ? Theme.base : Theme.cyan
                                }
                                Text {
                                    text: layoutButton.modelData.name
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    color: layoutButton.active ? Theme.base : Theme.text
                                }
                            }
                            MouseArea {
                                id: hover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.send("layout " + layoutButton.modelData.id)
                            }
                        }
                    }
                }
            }

            Item {
                id: controls
                y: 206
                width: parent.width
                height: 238

                Column {
                    width: (parent.width - 24) / 2
                    spacing: 10
                    SliderRow {
                        width: parent.width
                        label: "Inner gap"
                        display: win.s.gaps_in + " px"
                        value: win.s.gaps_in
                        from: 0
                        to: 64
                        step: 1
                        tint: Theme.green
                        onMoved: value => win.send("gaps_in " + Math.round(value))
                    }
                    SliderRow {
                        width: parent.width
                        label: "Outer gap"
                        display: win.s.gaps_out + " px"
                        value: win.s.gaps_out
                        from: 0
                        to: 128
                        step: 1
                        tint: Theme.green
                        onMoved: value => win.send("gaps_out " + Math.round(value))
                    }
                    SliderRow {
                        width: parent.width
                        label: "Border width"
                        display: win.s.border_size + " px"
                        value: win.s.border_size
                        from: 0
                        to: 12
                        step: 1
                        tint: Theme.red
                        onMoved: value => win.send("border " + Math.round(value))
                    }
                    SliderRow {
                        width: parent.width
                        label: "Corner rounding"
                        display: win.s.rounding + " px"
                        value: win.s.rounding
                        from: 0
                        to: 32
                        step: 1
                        tint: Theme.cyan
                        onMoved: value => win.send("rounding " + Math.round(value))
                    }
                }

                Column {
                    x: (parent.width - 24) / 2 + 24
                    width: (parent.width - 24) / 2
                    spacing: 10
                    SliderRow {
                        width: parent.width
                        label: "Window opacity"
                        display: Math.round((win.s.opacity ?? 1.0) * 100) + "%"
                        value: win.s.opacity ?? 1.0
                        from: 0.30
                        to: 1.0
                        step: 0.01
                        tint: Theme.blue
                        onMoved: value => win.send("opacity " + value.toFixed(2))
                    }
                    SliderRow {
                        width: parent.width
                        label: "Inactive opacity"
                        display: Math.round((win.s.inactive_opacity ?? 1.0) * 100) + "%"
                        value: win.s.inactive_opacity ?? 1.0
                        from: 0.30
                        to: 1.0
                        step: 0.01
                        tint: Theme.blue
                        onMoved: value => win.send("inactive_opacity " + value.toFixed(2))
                    }
                    SliderRow {
                        width: parent.width
                        label: "Blur size"
                        display: win.s.blur_size + " px"
                        value: win.s.blur_size
                        from: 0
                        to: 20
                        step: 1
                        tint: Theme.purple
                        onMoved: value => win.send("blur_size " + Math.round(value))
                    }
                    SliderRow {
                        width: parent.width
                        label: "Blur passes"
                        display: String(win.s.blur_passes)
                        value: win.s.blur_passes
                        from: 1
                        to: 5
                        step: 1
                        tint: Theme.purple
                        onMoved: value => win.send("blur_passes " + Math.round(value))
                    }
                }
            }

            Item {
                id: themeSection
                y: 462
                width: parent.width
                height: 64

                Text {
                    id: themeTitle
                    text: "THEME"
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.letterSpacing: 1.4
                    font.bold: true
                    color: Theme.muted
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: themeTitle.verticalCenter
                    text: Theme.themeNames[Theme.current] || Theme.current
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.cyan
                }
                Row {
                    id: themeRow
                    anchors.top: themeTitle.bottom
                    anchors.topMargin: 10
                    spacing: 8
                    Repeater {
                        model: Theme.themeIds
                        delegate: Rectangle {
                            id: themeButton
                            required property string modelData
                            readonly property bool active: Theme.current === modelData
                            readonly property var palette: Theme.palettes[modelData]
                            width: 168
                            height: 34
                            radius: 9
                            color: active ? Theme.blue : themeHover.containsMouse ? Theme.hover : Theme.surface
                            border.width: 1
                            border.color: active ? Theme.blue : Theme.line
                            Behavior on color { ColorAnimation { duration: 110 } }
                            Behavior on border.color { ColorAnimation { duration: 110 } }
                            Row {
                                anchors.centerIn: parent
                                spacing: 8
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 3
                                    Repeater {
                                        model: ["base", "blue", "cyan", "purple"]
                                        delegate: Rectangle {
                                            required property string modelData
                                            width: 9
                                            height: 9
                                            radius: 4.5
                                            color: themeButton.palette[modelData]
                                        }
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Theme.themeNames[themeButton.modelData] || themeButton.modelData
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    color: themeButton.active ? Theme.base : Theme.text
                                }
                            }
                            MouseArea {
                                id: themeHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Theme.setTheme(themeButton.modelData)
                            }
                        }
                    }
                }
            }

            Row {
                id: toggles
                y: 542
                width: parent.width
                height: 60
                spacing: 10

                Repeater {
                    model: [
                        { label: "Enable blur", field: "blur_enabled", command: "blur", tint: "green" },
                        { label: "Preserve split", field: "preserve_split", command: "preserve_split", tint: "purple" },
                        { label: "Animations", field: "animations", command: "animations", tint: "blue" }
                    ]
                    delegate: Rectangle {
                        id: toggleCard
                        required property var modelData
                        readonly property bool active: !!win.s[modelData.field]
                        readonly property color accent: modelData.tint === "green" ? Theme.green
                            : modelData.tint === "purple" ? Theme.purple : Theme.blue
                        width: (toggles.width - 130 - 30) / 3
                        height: 60
                        radius: 10
                        color: toggleMouse.containsMouse ? Theme.hover : Theme.surface
                        border.width: 1
                        border.color: toggleCard.active ? toggleCard.accent : Theme.line
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Behavior on border.color { ColorAnimation { duration: 110 } }
                        Text {
                            x: 12
                            width: parent.width - 12 - 36 - 12 - 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: toggleCard.modelData.label
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: 14
                            color: Theme.text
                        }
                        Rectangle {
                            x: parent.width - width - 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 36
                            height: 20
                            radius: 10
                            color: toggleCard.active ? toggleCard.accent : Theme.line
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Rectangle {
                                x: toggleCard.active ? parent.width - width - 2 : 2
                                anchors.verticalCenter: parent.verticalCenter
                                width: 16
                                height: 16
                                radius: 8
                                color: Theme.base
                                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            }
                        }
                        MouseArea {
                            id: toggleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.send(toggleCard.modelData.command + " " + (toggleCard.active ? 0 : 1))
                        }
                    }
                }

                Rectangle {
                    width: 130
                    height: parent.height
                    radius: 10
                    color: resetHover.containsMouse ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.22) : Theme.surface
                    border.width: 1
                    border.color: resetHover.containsMouse ? Theme.red : Theme.line
                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on border.color { ColorAnimation { duration: 110 } }
                    Row {
                        anchors.centerIn: parent
                        spacing: 7
                        Text {
                            text: "↺"
                            font.family: Theme.font
                            font.pixelSize: 18
                            color: resetHover.containsMouse ? Theme.red : Theme.muted
                        }
                        Text {
                            text: "Reset"
                            font.family: Theme.font
                            font.pixelSize: 14
                            color: resetHover.containsMouse ? Theme.red : Theme.text
                        }
                    }
                    MouseArea {
                        id: resetHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.send("reset")
                    }
                }
            }


            Item {
                id: edgeSection
                y: 618
                width: parent.width
                height: 60

                Text {
                    id: edgeTitle
                    text: "EDGE ANIMATION"
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.letterSpacing: 1.4
                    font.bold: true
                    color: Theme.muted
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: edgeTitle.verticalCenter
                    text: {
                        const value = win.s.edge_animation || "off"
                        return value.charAt(0).toUpperCase() + value.slice(1)
                    }
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.cyan
                }
                Row {
                    id: edgeRow
                    anchors.top: edgeTitle.bottom
                    anchors.topMargin: 8
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: [
                            { id: "off", label: "Off" },
                            { id: "pulse", label: "Pulse" },
                            { id: "comet", label: "Comet" },
                            { id: "aurora", label: "Aurora" }
                        ]
                        delegate: Rectangle {
                            id: edgeButton
                            required property var modelData
                            readonly property bool active: (win.s.edge_animation || "off") === modelData.id
                            width: (edgeRow.width - edgeRow.spacing * 3) / 4
                            height: 34
                            radius: 9
                            color: active ? Theme.cyan : edgeMouse.containsMouse ? Theme.hover : Theme.surface
                            border.width: 1
                            border.color: active ? Theme.cyan : Theme.line
                            Behavior on color { ColorAnimation { duration: 110 } }
                            Behavior on border.color { ColorAnimation { duration: 110 } }
                            Text {
                                anchors.centerIn: parent
                                text: edgeButton.modelData.label
                                font.family: Theme.font
                                font.pixelSize: 13
                                color: edgeButton.active ? Theme.base : Theme.text
                            }
                            MouseArea {
                                id: edgeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.send("edge_animation " + edgeButton.modelData.id)
                            }
                        }
                    }
                }
            }

            Text {
                x: 2
                y: parent.height - 28
                text: "● Applied live"
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.green
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 2
                y: parent.height - 28
                text: "Esc / Super+W to close"
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.muted
            }
        }
    }
}
