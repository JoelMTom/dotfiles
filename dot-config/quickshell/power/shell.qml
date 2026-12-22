import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io

ShellRoot {
    PanelWindow {
        id: panel
        anchors { bottom: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 240
        implicitHeight: 264
        color: "transparent"
        onWindowConnected: {
            // chadwm otherwise tiles the dock. Set the flag before mapping it.
            const win = contentItem.Window.window
            win.flags |= Qt.X11BypassWindowManagerHint
            win.title = "Power corner"
        }
        // Keep only the bottom-right hotspot active while the button is hidden.
        mask: Region {
            readonly property bool folded: !panel.expanded && panel.reveal === 0
            readonly property int extent: corner.opacity > 0 ? 64 : 32
            x: folded ? panel.width - extent : 0
            y: folded ? panel.height - extent : 0
            width: panel.width - x
            height: panel.height - y
        }

        property bool expanded: false
        property real reveal: expanded ? 1 : 0
        readonly property real contentReveal: Math.max(0, (reveal - 0.92) / 0.08)
        property string pending: ""
        property string message: ""
        readonly property int lip: 16
        readonly property color blue: "#7aa2f7"
        readonly property color red: "#f7768e"
        readonly property string icons: "JetBrainsMono Nerd Font"
        Behavior on reveal {
            NumberAnimation {
                duration: panel.expanded ? 320 : 240
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.24, 0.08, 0.18, 1, 1, 1]
            }
        }

        function closeMenu() {
            expanded = false
            pending = ""
            message = ""
        }

        function runAction(action) {
            if (command.running) return
            if (action.confirm && pending !== action.label) {
                pending = action.label
                return
            }
            closeMenu()
            command.exec(action.args)
        }

        Process {
            id: command
            onExited: (code, status) => {
                if (code !== 0) {
                    panel.message = "Action failed"
                    panel.expanded = true
                }
            }
        }

        Timer {
            running: panel.expanded && !hover.hovered
            interval: 450
            onTriggered: panel.closeMenu()
        }
        Timer {
            running: panel.pending !== ""
            interval: 5000
            onTriggered: panel.pending = ""
        }

        Item {
            id: corner
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: 62 + 176 * panel.reveal
            height: 62 + 198 * panel.reveal
            opacity: hover.hovered || panel.expanded || panel.reveal > 0 ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: 150; easing.type: Easing.InOutSine }
            }
            HoverHandler { id: hover }

            // Reverse curves at both ends flow into the bottom and right edges.
            Shape {
                id: edge
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: 1.5
                    strokeColor: hover.hovered ? panel.blue : "#414868"
                    Behavior on strokeColor { ColorAnimation { duration: 140 } }
                    fillColor: "#1a1b26"
                    startX: 0
                    startY: edge.height + 1
                    PathQuad {
                        controlX: panel.lip; controlY: edge.height
                        x: panel.lip; y: edge.height - panel.lip
                    }
                    PathLine { x: panel.lip; y: panel.lip + 25 }
                    PathQuad {
                        controlX: panel.lip; controlY: panel.lip
                        x: panel.lip + 25; y: panel.lip
                    }
                    PathLine { x: edge.width - panel.lip; y: panel.lip }
                    PathQuad {
                        controlX: edge.width; controlY: panel.lip
                        x: edge.width + 1; y: 0
                    }
                    PathLine { x: edge.width + 1; y: edge.height + 1 }
                }
            }

            Column {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.bottom: toggle.top
                anchors.bottomMargin: 12
                width: 198
                spacing: 4
                opacity: panel.contentReveal
                visible: opacity > 0
                enabled: panel.expanded && panel.reveal > 0.99

                Repeater {
                    model: [
                        { label: "Lock", icon: "", tint: "#7dcfff", args: ["loginctl", "lock-session", "auto"] },
                        { label: "Sleep", icon: "", tint: "#bb9af7", args: ["systemctl", "suspend"] },
                        { label: "Restart", icon: "", tint: "#e0af68", args: ["systemctl", "reboot"], confirm: true },
                        { label: "Shut down", icon: "", tint: "#f7768e", args: ["systemctl", "poweroff"], confirm: true }
                    ]
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        readonly property bool armed: panel.pending === modelData.label
                        width: parent.width
                        height: 40
                        radius: 11
                        color: armed ? modelData.tint : enabled && mouse.containsMouse ? "#283457" : "transparent"
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Text {
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            font.family: panel.icons
                            font.weight: Font.Medium
                            font.pixelSize: 18
                            color: row.armed ? "#1a1b26" : row.modelData.tint
                            text: row.modelData.icon
                        }
                        Text {
                            x: 48
                            anchors.verticalCenter: parent.verticalCenter
                            font.family: "JetBrainsMono Nerd Font"
                            font.weight: Font.Medium
                            font.pixelSize: 14
                            color: row.armed ? "#1a1b26" : "#c0caf5"
                            text: row.modelData.label + (row.armed ? "?" : "")
                        }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: panel.runAction(row.modelData)
                        }
                    }
                }
            }

            Text {
                anchors.left: toggle.left
                anchors.leftMargin: -150
                anchors.verticalCenter: toggle.verticalCenter
                opacity: panel.contentReveal
                font.family: "JetBrainsMono Nerd Font"
                font.weight: Font.Medium
                font.pixelSize: 12
                color: panel.message ? panel.red : "#a9b1d6"
                text: panel.message || (panel.pending ? "Click again" : "Power")
            }
            MouseArea {
                id: toggle
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: 46
                height: 46
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: panel.expanded ? panel.closeMenu() : panel.expanded = true
                // Morph the open ring into a straight crossbar; the two strokes
                // rotate together, so there are never two superimposed glyphs.
                Shape {
                    id: icon
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    preferredRendererType: Shape.CurveRenderer
                    readonly property real ring: 1 - panel.reveal
                    rotation: 45 * panel.reveal
                    scale: toggle.pressed ? 0.9 : toggle.containsMouse ? 1.08 : 1
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: toggle.containsMouse ? "#7dcfff" : panel.blue
                        Behavior on strokeColor { ColorAnimation { duration: 140 } }
                        strokeWidth: 2.4
                        capStyle: ShapePath.RoundCap
                        startX: 12; startY: 3
                        PathLine { x: 12; y: 20 - 9 * icon.ring }
                        PathMove { x: 4 + 3 * icon.ring; y: 12 - 6 * icon.ring }
                        PathCubic {
                            control1X: 7 - 6 * icon.ring; control1Y: 12 - icon.ring
                            control2X: 9 - 5 * icon.ring; control2Y: 12 + 9 * icon.ring
                            x: 12; y: 12 + 9 * icon.ring
                        }
                        PathCubic {
                            control1X: 15 + 5 * icon.ring; control1Y: 12 + 9 * icon.ring
                            control2X: 17 + 6 * icon.ring; control2Y: 12 - icon.ring
                            x: 20 - 3 * icon.ring; y: 12 - 6 * icon.ring
                        }
                    }
                }
            }
        }
    }
}
