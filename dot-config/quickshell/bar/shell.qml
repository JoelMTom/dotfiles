import QtQuick
import Quickshell

ShellRoot {
    id: root
    BarState { id: desktop }
    property string page: ""
    function toggle(name) { page = page === name ? "" : name }
    readonly property bool showHistory: page === "notifications"
    onShowHistoryChanged: desktop.send(showHistory ? "history" : "hide")

    // chadwm tiles ordinary docks. Follow its original bar's physical bounds
    // including per-tag gaps and the space it sets aside for XEmbed icons.
    Window {
        id: bar
        title: "Tokyo bar"
        flags: Qt.X11BypassWindowManagerHint | Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
        color: "transparent"
        readonly property real ratio: Screen.devicePixelRatio
        x: Math.round((desktop.wm.x ?? 0) / ratio)
        y: Math.round((desktop.wm.y ?? 0) / ratio)
        width: Math.floor((desktop.wm.w ?? 1) / ratio)
        height: Math.round((desktop.wm.h ?? 36) / ratio)
        visible: !desktop.wm.hidden
        onVisibleChanged: if (!visible) root.page = ""
        readonly property bool compact: width < 1060
        readonly property bool narrow: width < 840

        Rectangle {
            anchors.fill: parent
            radius: 11
            color: "#f21a1b26"
            border.color: "#70343b58"
            HoverHandler { id: overBar }

            Row {
                id: left
                x: 6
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
                            model: ["󰈹", "", "", "󰉋", ""]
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
                anchors.rightMargin: 6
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
        flags: bar.flags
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
        x: bar.x + (shown === "calendar" ? Math.round((bar.width - width) / 2)
                   : shown === "media" ? 0 : bar.width - width)
        readonly property bool above: bar.y > Screen.height / 2
        y: above ? bar.y - height : bar.y + bar.height
        Rectangle {
            id: card
            width: parent.width
            height: body.implicitHeight + (popup.shown === "wifi" ? 22 : 36)
            radius: 14
            color: "#fc1a1b26"
            border.color: Theme.line
            opacity: root.page !== "" ? 1 : 0
            y: 8 * (popup.above ? 1 - opacity : opacity)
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
