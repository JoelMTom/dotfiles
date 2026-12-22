import QtQuick
import QtQuick.Shapes
import Quickshell

ShellRoot {
    id: root
    BarState { id: desktop }
    property string page: ""
    function toggle(name) { page = page === name ? "" : name }
    readonly property bool showHistory: page === "notifications"
    onShowHistoryChanged: desktop.send(showHistory ? "history" : "hide")

    // Fill the gap between chadwm's reserved bar area and the screen edges.
    // In monocle mode chadwm can move the bar below the windows.
    PanelWindow {
        id: bar
        anchors { left: true; right: true; top: !bar.atBottom; bottom: bar.atBottom }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        onWindowConnected: {
            const win = contentItem.Window.window
            win.flags |= Qt.X11BypassWindowManagerHint | Qt.WindowDoesNotAcceptFocus
            win.title = "Tokyo bar"
        }
        readonly property real ratio: screen.devicePixelRatio
        // Keep the last visible bar geometry so hiding via Super+B doesn't
        // collapse the panel while it animates away.
        property var lastLayout: ({ x: 0, y: 0, w: 0, h: 36 })
        readonly property var geom: desktop.wm.hidden ? lastLayout : desktop.wm
        Connections {
            target: desktop
            function onWmChanged() {
                if (!desktop.wm.hidden)
                    bar.lastLayout = ({ x: desktop.wm.x, y: desktop.wm.y, w: desktop.wm.w, h: desktop.wm.h })
            }
        }
        readonly property real nativeY: (bar.geom.y ?? 0) / ratio
        readonly property int nativeHeight: Math.round((bar.geom.h ?? 36) / ratio)
        readonly property bool atBottom: nativeY > screen.height / 2
        readonly property int depth: Math.max(nativeHeight, Math.round(atBottom
            ? screen.height - nativeY : nativeY + (bar.geom.h ?? 36) / ratio))
        readonly property int lip: 16
        readonly property int inset: Math.round((bar.geom.x ?? 0) / ratio)
        readonly property int trayX: inset + Math.round((bar.geom.w ?? 0) / ratio)
        readonly property int trayWidth: width - trayX - inset
        readonly property bool want: !desktop.wm.hidden
        property real reveal: want ? 1 : 0
        Behavior on reveal {
            NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
        }
        implicitHeight: depth + lip
        visible: want || reveal > 0.001
        onWantChanged: if (!want) root.page = ""
        readonly property bool compact: trayX < 1060
        readonly property bool narrow: trayX < 840

        // Pass clicks through the transparent strip and the native XEmbed tray.
        mask: Region {
            width: bar.width
            height: bar.height
            Region {
                intersection: Intersection.Subtract
                // Extend past the window so only the two inner arcs clip it.
                x: 1
                y: bar.atBottom ? -bar.lip - 1 : bar.depth + 1
                width: bar.width - 2
                height: 2 * bar.lip
                radius: bar.lip
            }
            Region {
                intersection: Intersection.Subtract
                x: bar.trayX
                y: Math.round(bar.nativeY) - (bar.atBottom ? bar.screen.height - bar.height : 0)
                width: bar.trayWidth > 2 ? bar.trayWidth : 0
                height: bar.nativeHeight
                radius: Math.round(10 / bar.ratio) // Picom rounds the tray in physical pixels.
            }
        }

        Item {
            id: surface
            anchors.fill: parent
            y: (bar.atBottom ? 1 : -1) * (1 - bar.reveal) * (bar.height + 2)
            opacity: bar.reveal

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                transform: Scale { origin.y: bar.height / 2; yScale: bar.atBottom ? -1 : 1 }
                ShapePath {
                    fillColor: "#f21a1b26"
                    strokeColor: Theme.line
                    strokeWidth: 1
                    startX: -1
                    startY: -1
                    PathLine { x: -1; y: bar.height }
                    PathQuad {
                        controlX: 0; controlY: bar.depth
                        x: bar.lip; y: bar.depth
                    }
                    PathLine { x: bar.width - bar.lip; y: bar.depth }
                    PathQuad {
                        controlX: bar.width; controlY: bar.depth
                        x: bar.width + 1; y: bar.height
                    }
                    PathLine { x: bar.width + 1; y: -1 }
                    PathLine { x: -1; y: -1 }
                }
            }
            Item {
                width: parent.width
                height: bar.depth
                y: bar.atBottom ? bar.lip : 0
                HoverHandler { id: overBar }

                Row {
                    id: left
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Chip {
                        icon: ""
                        iconSize: 19
                        tint: Theme.cyan
                        onClicked: Quickshell.execDetached(["rofi", "-show", "drun"])
                    }
                    Item {
                        width: tags.width
                        height: 26
                        Rectangle {
                            x: (desktop.wm.tag ?? 0) * (width + tags.spacing)
                            width: bar.narrow ? 28 : 36
                            height: parent.height
                            radius: 8
                            color: Theme.blue
                            Behavior on x { NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
                        }
                        Row {
                            id: tags
                            spacing: 3
                            Repeater {
                                model: ["", "󰈹", "", "󰉋", ""]
                                Chip {
                                    required property int index
                                    required property string modelData
                                    readonly property bool active: desktop.wm.tag === index
                                    width: bar.narrow ? 28 : 36
                                    icon: modelData
                                    tint: active ? Theme.base : (desktop.wm.occupied & (1 << index)) ? Theme.cyan : Theme.muted
                                    color: hovered && !active ? Theme.hover : "transparent"
                                    onClicked: event => {
                                        root.page = ""
                                        const move = event.modifiers & (Qt.MetaModifier | Qt.ShiftModifier)
                                        const multi = event.button === Qt.RightButton || (event.modifiers & Qt.ControlModifier)
                                        desktop.send("tag " + index + " " + ((move ? 1 : 0) | (multi ? 4 : 0)))
                                    }
                                    onScrolled: direction => desktop.send("tag " + ((desktop.wm.tag + 5 - direction) % 5) + " 0")
                                }
                            }
                        }
                    }
                    Chip {
                        visible: desktop.player !== null && !bar.narrow
                        icon: desktop.player?.isPlaying ? "󰎈" : "󰏤"
                        tint: Theme.purple
                        label: bar.compact ? "" : desktop.player?.trackTitle || desktop.player?.identity || ""
                        maxLabelWidth: Math.max(0, Math.min(250, clock.x - x - 65))
                        selected: root.page === "media"
                        onClicked: root.toggle("media")
                    }
                }

                Chip {
                    id: clock
                    anchors.centerIn: parent
                    icon: "󰃭"
                    label: Qt.formatDateTime(desktop.today, bar.compact ? "HH:mm" : "ddd, dd MMM  ·  HH:mm")
                    selected: root.page === "calendar"
                    onClicked: root.toggle("calendar")
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: Math.max(14, bar.width - bar.trayX + 6)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Chip {
                        icon: "󰏔"
                        tint: Theme.green
                        label: String(desktop.updates.length)
                        visible: desktop.updates.length > 0 && !bar.compact
                        onClicked: root.toggle("system")
                    }
                    Chip {
                        icon: "󰓅"
                        tint: Theme.purple
                        selected: root.page === "system"
                        onClicked: root.toggle("system")
                    }
                    Chip {
                        icon: desktop.notifications.paused ? "󰂛" : "󰂚"
                        tint: desktop.notifications.paused ? Theme.gold : Theme.blue
                        label: desktop.notifications.waiting ? String(desktop.notifications.waiting) : ""
                        selected: root.page === "notifications"
                        onClicked: event => {
                            if (event.button === Qt.RightButton) desktop.send("pause")
                            else root.toggle("notifications")
                        }
                    }
                    Rectangle {
                        color: Theme.surface
                        radius: 8
                        width: controls.width
                        height: 26
                        Row {
                            id: controls
                            Chip {
                                id: wifi
                                icon: desktop.wifiIcon
                                tint: desktop.network ? Theme.cyan : Theme.muted
                                onClicked: root.toggle("controls")
                            }
                            Chip {
                                icon: desktop.adapter?.enabled ? "󰂯" : "󰂲"
                                tint: desktop.adapter?.enabled ? Theme.blue : Theme.muted
                                visible: !!desktop.adapter && !bar.narrow
                                onClicked: root.toggle("controls")
                            }
                            Chip {
                                icon: desktop.volumeIcon
                                tint: desktop.audio?.muted ? Theme.red : Theme.purple
                                label: bar.compact || !desktop.audio || desktop.audio.muted ? "" : desktop.volume + "%"
                                onScrolled: direction => desktop.setVolume(desktop.volume + direction * 5)
                                onClicked: event => {
                                    if (event.button !== Qt.LeftButton && desktop.audio)
                                        desktop.audio.muted = !desktop.audio.muted
                                    else root.toggle("controls")
                                }
                            }
                            Chip {
                                icon: "󰃠"
                                tint: Theme.gold
                                visible: desktop.stats.brightness != null && !bar.narrow
                                label: bar.compact ? "" : desktop.brightness + "%"
                                onScrolled: direction => desktop.setBrightness(desktop.brightness + direction * 5)
                                onClicked: root.toggle("controls")
                            }
                            Chip {
                                visible: !!desktop.battery?.isPresent
                                icon: desktop.batteryIcon
                                label: (desktop.low ? "Low  " : "") + desktop.charge + "%"
                                tint: desktop.low ? Theme.red : Theme.green
                                background: desktop.low ? "#512f46" : "transparent"
                                onClicked: root.toggle("controls")
                            }
                        }
                    }
                }
            }
        }
    }

    Timer {
        interval: 450
        running: root.page !== "" && !overBar.hovered && !overPopup.hovered
        onTriggered: root.page = ""
    }
    Timer {
        interval: 350
        running: wifi.hovered && root.page === ""
        onTriggered: if (wifi.hovered) root.page = "wifi"
    }
    Connections {
        target: wifi
        function onHoveredChanged() {
            if (!wifi.hovered && root.page === "wifi") root.page = ""
        }
    }
    Window {
        id: popup
        title: "Tokyo dropdown"
        flags: Qt.X11BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
        color: "transparent"
        property string shown: ""
        Connections {
            target: root
            function onPageChanged() {
                if (root.page !== "") popup.shown = root.page
            }
        }
        visible: bar.visible && (root.page !== "" || card.opacity > 0)
        width: shown === "wifi" ? 260 : 354
        height: card.height + 8
        x: bar.screen.x + (shown === "calendar" ? Math.round((bar.width - width) / 2)
                         : shown === "media" ? 10 : Math.min(bar.trayX, bar.width - 10) - width)
        y: bar.screen.y + (bar.atBottom ? bar.screen.height - bar.depth - height : bar.depth)
        Rectangle {
            id: card
            width: parent.width
            height: body.implicitHeight + (popup.shown === "wifi" ? 22 : 36)
            radius: 14
            color: "#fc1a1b26"
            border.color: Theme.line
            opacity: root.page !== "" ? 1 : 0
            y: 8 * (bar.atBottom ? 1 - opacity : opacity)
            Behavior on opacity { NumberAnimation { duration: 155; easing.type: Easing.OutCubic } }
            HoverHandler { id: overPopup }
            Loader {
                id: body
                width: parent.width - 36
                anchors.centerIn: parent
                active: popup.visible
                sourceComponent: {
                    switch (popup.shown) {
                    case "calendar": return calendar
                    case "controls": return controlCenter
                    case "media": return media
                    case "system": return monitor
                    case "notifications": return notices
                    case "wifi": return tooltip
                    default: return null
                    }
                }
            }
        }
    }
    Component { id: calendar; CalendarView { today: desktop.today } }
    Component { id: monitor; SystemView { dataSource: desktop } }
    Component { id: notices; NotificationsView { dataSource: desktop } }
    Component { id: media; PlayerView { player: desktop.player } }
    Component {
        id: controlCenter
        ControlsView {
            dataSource: desktop
            onLaunch: command => {
                root.page = ""
                Quickshell.execDetached(["ghostty", "-e", command])
            }
        }
    }
    Component {
        id: tooltip
        Label {
            text: desktop.network?.name || (desktop.wireless ? "Disconnected" : "Wi-Fi off")
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
