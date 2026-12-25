import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: win
    title: "chadwm settings"
    visible: true
    implicitWidth: 820
    implicitHeight: 832
    color: "transparent"
    onClosed: Qt.quit()

    property var s: ({
        layout: 0,
        mfact: 0.50,
        nmaster: 1,
        inner: 0,
        outer: 0,
        gaps: 1,
        border: 0,
        showbar: 1,
        showtab: 0,
        tag: 0,
        topbar: 1,
        opacity: 1.0,
        blur_strength: 0,
        edge_animation: "off"
    })

    readonly property var layouts: [
        { symbol: "[@]", name: "Spiral" },
        { symbol: "[]=", name: "Tile" },
        { symbol: "[M]", name: "Monocle" },
        { symbol: "[\\]", name: "Dwindle" },
        { symbol: "H[]", name: "Deck" },
        { symbol: "TTT", name: "Bstack" },
        { symbol: "===", name: "Bottom" },
        { symbol: "HHH", name: "Grid" },
        { symbol: "###", name: "N-row" },
        { symbol: "---", name: "Horiz" },
        { symbol: ":::", name: "Gapless" },
        { symbol: "|M|", name: "Centered" },
        { symbol: ">M>", name: "Float M" },
        { symbol: "><>", name: "Floating" }
    ]

    readonly property string layoutName: layouts[s.layout] ? layouts[s.layout].name : "Custom"
    readonly property string workspaceName: s.tag >= 0 ? "Workspace " + (s.tag + 1) : "All workspaces"

    function send(command) {
        if (bridge.running)
            bridge.write(command + "\n")
    }

    function closeWindow() {
        Qt.quit()
    }

    Process {
        id: bridge
        command: ["python", "-u", Quickshell.shellPath("bridge.py")]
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
                        text: "chadwm settings"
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
                height: 218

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
                    columns: 4
                    spacing: 8
                    Repeater {
                        model: win.layouts
                        delegate: Rectangle {
                            id: layoutButton
                            required property var modelData
                            required property int index
                            readonly property bool active: win.s.layout === index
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
                                onClicked: win.send("layout " + layoutButton.index)
                            }
                        }
                    }
                }
            }

            Item {
                id: controls
                y: 326
                width: parent.width
                height: 176

                Column {
                    width: (parent.width - 24) / 2
                    spacing: 10
                    SliderRow {
                        width: parent.width
                        label: "Master ratio"
                        display: Math.round(win.s.mfact * 100) + "%"
                        value: win.s.mfact
                        from: 0.05
                        to: 0.95
                        step: 0.01
                        tint: Theme.blue
                        onMoved: value => win.send("mfact " + value.toFixed(2))
                    }
                    SliderRow {
                        width: parent.width
                        label: "Inner gap"
                        display: win.s.inner + " px"
                        value: win.s.inner
                        from: 0
                        to: 32
                        step: 1
                        tint: Theme.green
                        onMoved: value => win.send("inner " + Math.round(value))
                    }
                    SliderRow {
                        width: parent.width
                        label: "Border width"
                        display: win.s.border + " px"
                        value: win.s.border
                        from: 0
                        to: 12
                        step: 1
                        tint: Theme.red
                        onMoved: value => win.send("border " + Math.round(value))
                    }
                }

                Column {
                    x: (parent.width - 24) / 2 + 24
                    width: (parent.width - 24) / 2
                    spacing: 10

                    Item {
                        width: parent.width
                        height: 52
                        Text {
                            x: 2
                            y: 0
                            text: "Master windows"
                            font.family: Theme.font
                            font.pixelSize: 14
                            color: Theme.text
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 2
                            anchors.verticalCenter: captionRow.verticalCenter
                            text: String(win.s.nmaster)
                            font.family: Theme.font
                            font.pixelSize: 14
                            font.bold: true
                            color: Theme.purple
                        }
                        Row {
                            id: captionRow
                            y: 24
                            width: parent.width
                            height: 26
                            spacing: 6
                            Rectangle {
                                width: 34
                                height: 26
                                radius: 8
                                color: minusMouse.containsMouse ? Theme.hover : Theme.surface
                                border.width: 1
                                border.color: Theme.line
                                Text {
                                    anchors.centerIn: parent
                                    text: "−"
                                    font.family: Theme.font
                                    font.pixelSize: 18
                                    color: Theme.text
                                }
                                MouseArea {
                                    id: minusMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.send("nmaster " + Math.max(0, win.s.nmaster - 1))
                                }
                            }
                            Rectangle {
                                width: parent.width - 80
                                height: 26
                                radius: 8
                                color: Theme.surface
                                border.width: 1
                                border.color: Theme.line
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Repeater {
                                        model: 5
                                        delegate: Rectangle {
                                            required property int index
                                            width: 5
                                            height: 12
                                            radius: 2.5
                                            color: index < win.s.nmaster ? Theme.purple : Theme.line
                                        }
                                    }
                                }
                            }
                            Rectangle {
                                width: 34
                                height: 26
                                radius: 8
                                color: plusMouse.containsMouse ? Theme.hover : Theme.surface
                                border.width: 1
                                border.color: Theme.line
                                Text {
                                    anchors.centerIn: parent
                                    text: "+"
                                    font.family: Theme.font
                                    font.pixelSize: 18
                                    color: Theme.text
                                }
                                MouseArea {
                                    id: plusMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.send("nmaster " + Math.min(9, win.s.nmaster + 1))
                                }
                            }
                        }
                    }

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
                        label: "Blur strength"
                        display: (win.s.blur_strength ?? 0) <= 0 ? "Off" : String(win.s.blur_strength)
                        value: win.s.blur_strength ?? 0
                        from: 0
                        to: 20
                        step: 1
                        tint: Theme.purple
                        onMoved: value => win.send("blurstrength " + Math.round(value))
                    }
                }
            }

            Item {
                id: themeSection
                y: 526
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
                y: 610
                width: parent.width
                height: 60
                spacing: 10

                Rectangle {
                    width: 150
                    height: parent.height
                    radius: 10
                    color: barHover.containsMouse ? Theme.hover : Theme.surface
                    border.width: 1
                    border.color: win.s.showbar ? Theme.blue : Theme.line
                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on border.color { ColorAnimation { duration: 110 } }
                    Text {
                        x: 12
                        width: parent.width - x - 36 - 12 - 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Show bar"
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
                        color: win.s.showbar ? Theme.blue : Theme.line
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Rectangle {
                            x: win.s.showbar ? parent.width - width - 2 : 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16
                            height: 16
                            radius: 8
                            color: Theme.base
                            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                    }
                    MouseArea {
                        id: barHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.send("showbar " + (win.s.showbar ? 0 : 1))
                    }
                }

                Rectangle {
                    width: 176
                    height: parent.height
                    radius: 10
                    color: gapsHover.containsMouse ? Theme.hover : Theme.surface
                    border.width: 1
                    border.color: win.s.gaps ? Theme.green : Theme.line
                    Behavior on color { ColorAnimation { duration: 110 } }
                    Behavior on border.color { ColorAnimation { duration: 110 } }
                    Text {
                        x: 12
                        width: parent.width - x - 36 - 12 - 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Enable gaps"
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
                        color: win.s.gaps ? Theme.green : Theme.line
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Rectangle {
                            x: win.s.gaps ? parent.width - width - 2 : 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16
                            height: 16
                            radius: 8
                            color: Theme.base
                            Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        }
                    }
                    MouseArea {
                        id: gapsHover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.send("gaps " + (win.s.gaps ? 0 : 1))
                    }
                }

                Rectangle {
                    width: 226
                    height: parent.height
                    radius: 10
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.line
                    Text {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Tabs"
                        font.family: Theme.font
                        font.pixelSize: 14
                        color: Theme.text
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Repeater {
                            model: [
                                { label: "Never", value: 0 },
                                { label: "Auto", value: 1 },
                                { label: "Always", value: 3 }
                            ]
                            delegate: Rectangle {
                                id: tabChoice
                                required property var modelData
                                readonly property bool active: win.s.showtab === modelData.value
                                width: 52
                                height: 26
                                radius: 8
                                color: active ? Theme.purple : tabMouse.containsMouse ? Theme.hover : Theme.base
                                border.width: 1
                                border.color: active ? Theme.purple : Theme.line
                                Behavior on color { ColorAnimation { duration: 110 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: tabChoice.modelData.label
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: tabChoice.active ? Theme.base : Theme.text
                                }
                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.send("showtab " + tabChoice.modelData.value)
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width - 150 - 176 - 226 - 30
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
                y: 682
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
