import QtQuick
import QtQuick.Shapes
import Quickshell

ShellRoot {
    id: root
    BarState { id: desktop }
    property string page: ""
    property string shownPage: ""
    property string pendingPage: ""
    property real pageReveal: 0
    property bool menuTargetOpen: false
    readonly property real pageContentReveal: Math.max(0, (pageReveal - 0.92) / 0.08)
    property real anchorX: 0
    property real anchorW: 36
    property real pendingAnchorX: 0
    property real pendingAnchorW: 36
    Timer {
        id: switchTimer
        interval: 240
        onTriggered: {
            if (root.page === "" || root.pendingPage === "") return
            root.anchorX = root.pendingAnchorX
            root.anchorW = root.pendingAnchorW
            root.shownPage = root.pendingPage
            root.pendingPage = ""
            root.menuTargetOpen = true
            root.pageReveal = 1
        }
    }
    onPageChanged: {
        if (page === "") {
            pendingPage = ""
            switchTimer.stop()
            menuTargetOpen = false
            pageReveal = 0
            return
        }
        if (page !== shownPage && (pageReveal > 0.001 || switchTimer.running)) {
            pendingPage = page
            menuTargetOpen = false
            pageReveal = 0
            switchTimer.restart()
        } else if (!switchTimer.running) {
            shownPage = page
            menuTargetOpen = true
            pageReveal = 1
        }
    }
    function formatRate(kbps) {
        const value = Math.max(0, Number(kbps) || 0)
        if (value >= 1024) return (value / 1024).toFixed(1) + "M"
        if (value >= 100) return Math.round(value) + "K"
        if (value >= 10) return value.toFixed(0) + "K"
        return value.toFixed(1) + "K"
    }
    function anchorAt(item) {
        const p = item.mapToItem(surface, 0, 0)
        anchorX = p.x + item.width / 2
        anchorW = item.width
    }
    function toggle(name, item) {
        if (page === name) {
            page = ""
            return
        }
        if (item) {
            if (page !== "" && (pageReveal > 0.001 || switchTimer.running)) {
                const p = item.mapToItem(surface, 0, 0)
                pendingAnchorX = p.x + item.width / 2
                pendingAnchorW = item.width
            } else {
                anchorAt(item)
            }
        }
        page = name
    }
    Behavior on pageReveal {
        NumberAnimation {
            duration: root.menuTargetOpen ? 320 : 240
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.24, 0.08, 0.18, 1, 1, 1]
        }
    }
    readonly property bool showHistory: page === "notifications"
    onShowHistoryChanged: desktop.send(showHistory ? "history" : "hide")

    property bool volumeOsdReady: false
    property bool volumeOsdShown: false
    property bool volumeOsdHovered: false
    property bool volumeOsdDragging: false
    property real volumeDragStartY: 0
    property real volumeDragStartValue: 0
    readonly property bool volumeOsdActive: volumeOsdShown || volumeOsdHovered || volumeOsdDragging
    property real volumeOsdReveal: volumeOsdActive ? 1 : 0
    Behavior on volumeOsdReveal {
        NumberAnimation {
            duration: root.volumeOsdActive ? 320 : 240
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.24, 0.08, 0.18, 1, 1, 1]
        }
    }
    function showVolumeOsd() {
        if (!root.volumeOsdReady) return
        root.volumeOsdShown = true
        volumeOsdHideTimer.restart()
    }
    Timer {
        id: volumeOsdReadyTimer
        interval: 1500
        running: true
        onTriggered: root.volumeOsdReady = true
    }
    Timer {
        id: volumeOsdHideTimer
        interval: 1400
        onTriggered: {
            if (root.volumeOsdHovered || root.volumeOsdDragging) restart()
            else root.volumeOsdShown = false
        }
    }
    Connections {
        target: desktop
        function onVolumeChanged() { root.showVolumeOsd() }
        function onMutedChanged() { root.showVolumeOsd() }
    }

    property bool brightnessOsdReady: false
    property bool brightnessOsdShown: false
    property bool brightnessOsdHovered: false
    property bool brightnessOsdDragging: false
    property real brightnessDragStartY: 0
    property real brightnessDragStartValue: 0
    readonly property bool brightnessOsdActive: brightnessOsdShown || brightnessOsdHovered || brightnessOsdDragging
    property real brightnessOsdReveal: brightnessOsdActive ? 1 : 0
    Behavior on brightnessOsdReveal {
        NumberAnimation {
            duration: root.brightnessOsdActive ? 320 : 240
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.24, 0.08, 0.18, 1, 1, 1]
        }
    }
    function showBrightnessOsd() {
        if (!root.brightnessOsdReady) return
        root.brightnessOsdShown = true
        brightnessOsdHideTimer.restart()
    }
    Timer {
        id: brightnessOsdReadyTimer
        interval: 1500
        running: true
        onTriggered: root.brightnessOsdReady = true
    }
    Timer {
        id: brightnessOsdHideTimer
        interval: 1400
        onTriggered: {
            if (root.brightnessOsdHovered || root.brightnessOsdDragging) restart()
            else root.brightnessOsdShown = false
        }
    }
    Connections {
        target: desktop
        function onBrightnessChanged() { root.showBrightnessOsd() }
    }

    // Fill the gap between chadwm's reserved bar area and the screen edges.
    // In monocle mode chadwm can move the bar below the windows.
    PanelWindow {
        id: bar
        anchors { left: true; right: true; top: !bar.atBottom; bottom: bar.atBottom }
        exclusionMode: desktop.wayland ? ExclusionMode.Normal : ExclusionMode.Ignore
        focusable: false
        color: "transparent"
        Binding {
            target: bar
            property: "exclusiveZone"
            value: bar.depth
            when: desktop.wayland
        }
        onWindowConnected: {
            if (desktop.wayland) return
            const win = contentItem.Window.window
            win.flags |= Qt.X11BypassWindowManagerHint | Qt.WindowDoesNotAcceptFocus
            win.title = "Tokyo bar"
        }
        readonly property real ratio: desktop.wayland ? 1 : screen.devicePixelRatio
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
        // Keep a stable layer surface height on Wayland so opening/closing menus
        // doesn't trigger a compositor resize on every animation frame.
        readonly property int menuMaxHeight: 480
        implicitHeight: depth + Math.max(lip, desktop.wayland
            ? menuMaxHeight
            : (root.pageReveal > 0 ? card.targetHeight : 0))
        visible: want || reveal > 0.001
        onWantChanged: if (!want) root.page = ""
        readonly property bool compact: trayX < 1060
        readonly property bool narrow: trayX < 840
        readonly property real shapeLeft: Math.max(lip, Math.min(width - lip, card.x))
        readonly property real shapeRight: Math.max(shapeLeft, Math.min(width - lip, card.x + card.width))
        readonly property real menuHeight: card.height
        readonly property real menuRadius: Math.max(0, Math.min(card.corner, menuHeight / 2, (shapeRight - shapeLeft) / 2))
        readonly property real menuLeftFillet: Math.max(0, Math.min(lip, menuHeight / 2, shapeLeft - lip))
        readonly property real menuRightFillet: Math.max(0, Math.min(lip, menuHeight / 2, width - lip - shapeRight))
        readonly property real menuBottom: depth + menuHeight

        // Keep input on the bar strip, the outer edge curves and the expanded
        // menu, passing clicks through transparent space and the XEmbed tray.
        mask: Region {
            x: 0
            y: bar.atBottom ? bar.height - bar.depth - 2 : 0
            width: bar.width
            height: bar.depth + 2
            Region {
                intersection: Intersection.Combine
                x: 0
                y: bar.atBottom ? bar.height - bar.depth - bar.lip - 2 : bar.depth - 2
                width: bar.lip + 2
                height: bar.lip + 4
            }
            Region {
                intersection: Intersection.Combine
                x: bar.width - bar.lip - 2
                y: bar.atBottom ? bar.height - bar.depth - bar.lip - 2 : bar.depth - 2
                width: bar.lip + 2
                height: bar.lip + 4
            }
            Region {
                intersection: Intersection.Subtract
                x: bar.trayX
                y: Math.round(bar.nativeY) - (bar.atBottom ? bar.screen.height - bar.height : 0)
                width: bar.trayWidth > 2 ? bar.trayWidth : 0
                height: bar.nativeHeight
                radius: Math.round(10 / bar.ratio) // Picom rounds the tray in physical pixels.
            }
            Region {
                intersection: Intersection.Combine
                x: card.x - bar.menuLeftFillet - 2
                y: card.y - 2
                width: root.pageReveal > 0 ? card.width + bar.menuLeftFillet + bar.menuRightFillet + 4 : 0
                height: root.pageReveal > 0 ? card.height + 4 : 0
                radius: Math.round(card.corner)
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
                    fillColor: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.86)
                    strokeWidth: 0
                    startX: -1
                    startY: -1
                    PathLine { x: -1; y: bar.depth + bar.lip }
                    PathQuad {
                        controlX: 0; controlY: bar.depth
                        x: bar.lip; y: bar.depth
                    }
                    PathLine { x: bar.shapeLeft - bar.menuLeftFillet; y: bar.depth }
                    PathQuad {
                        controlX: bar.shapeLeft; controlY: bar.depth
                        x: bar.shapeLeft; y: bar.depth + bar.menuLeftFillet
                    }
                    PathLine { x: bar.shapeLeft; y: bar.menuBottom - bar.menuRadius }
                    PathQuad {
                        controlX: bar.shapeLeft; controlY: bar.menuBottom
                        x: bar.shapeLeft + bar.menuRadius; y: bar.menuBottom
                    }
                    PathLine { x: bar.shapeRight - bar.menuRadius; y: bar.menuBottom }
                    PathQuad {
                        controlX: bar.shapeRight; controlY: bar.menuBottom
                        x: bar.shapeRight; y: bar.menuBottom - bar.menuRadius
                    }
                    PathLine { x: bar.shapeRight; y: bar.depth + bar.menuRightFillet }
                    PathQuad {
                        controlX: bar.shapeRight; controlY: bar.depth
                        x: bar.shapeRight + bar.menuRightFillet; y: bar.depth
                    }
                    PathLine { x: bar.width - bar.lip; y: bar.depth }
                    PathQuad {
                        controlX: bar.width; controlY: bar.depth
                        x: bar.width + 1; y: bar.depth + bar.lip
                    }
                    PathLine { x: bar.width + 1; y: -1 }
                    PathLine { x: -1; y: -1 }
                }
                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Theme.blue
                    strokeWidth: 1.5
                    startX: -1
                    startY: bar.depth + bar.lip
                    PathQuad {
                        controlX: 0; controlY: bar.depth
                        x: bar.lip; y: bar.depth
                    }
                    PathLine { x: bar.shapeLeft - bar.menuLeftFillet; y: bar.depth }
                    PathQuad {
                        controlX: bar.shapeLeft; controlY: bar.depth
                        x: bar.shapeLeft; y: bar.depth + bar.menuLeftFillet
                    }
                    PathLine { x: bar.shapeLeft; y: bar.menuBottom - bar.menuRadius }
                    PathQuad {
                        controlX: bar.shapeLeft; controlY: bar.menuBottom
                        x: bar.shapeLeft + bar.menuRadius; y: bar.menuBottom
                    }
                    PathLine { x: bar.shapeRight - bar.menuRadius; y: bar.menuBottom }
                    PathQuad {
                        controlX: bar.shapeRight; controlY: bar.menuBottom
                        x: bar.shapeRight; y: bar.menuBottom - bar.menuRadius
                    }
                    PathLine { x: bar.shapeRight; y: bar.depth + bar.menuRightFillet }
                    PathQuad {
                        controlX: bar.shapeRight; controlY: bar.depth
                        x: bar.shapeRight + bar.menuRightFillet; y: bar.depth
                    }
                    PathLine { x: bar.width - bar.lip; y: bar.depth }
                    PathQuad {
                        controlX: bar.width; controlY: bar.depth
                        x: bar.width + 1; y: bar.depth + bar.lip
                    }
                }
            }
            Item {
                width: parent.width
                height: bar.depth
                y: bar.atBottom ? bar.height - bar.depth : 0
                HoverHandler { id: overBar }

                Row {
                    id: left
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Chip {
                        icon: ""
                        iconSize: 21
                        tint: Theme.cyan
                        onClicked: Quickshell.execDetached(["rofi", "-show", "drun"])
                    }
                    Item {
                        width: tags.width
                        height: 26
                        WorkspaceBubble {
                            anchors.fill: parent
                            index: desktop.wm.tag ?? 0
                            tagWidth: bar.narrow ? 28 : 36
                            spacing: tags.spacing
                            baseHeight: 30
                            tint: Theme.blue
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
                        id: mediaChip
                        visible: desktop.player !== null && !bar.narrow
                        icon: desktop.player?.isPlaying ? "󰎈" : "󰏤"
                        tint: Theme.purple
                        label: bar.compact ? "" : desktop.player?.trackTitle || desktop.player?.identity || ""
                        maxLabelWidth: Math.max(0, Math.min(250, clock.x - x - 65))
                        selected: root.page === "media"
                        onClicked: root.toggle("media", mediaChip)
                    }
                }

                Chip {
                    id: clock
                    anchors.centerIn: parent
                    icon: "󰃭"
                    label: Qt.formatDateTime(desktop.today, bar.compact ? "HH:mm" : "ddd, dd MMM  ·  HH:mm")
                    selected: root.page === "calendar"
                    onClicked: root.toggle("calendar", clock)
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: Math.max(14, bar.width - bar.trayX + 6)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Chip {
                        id: updatesChip
                        icon: "󰏔"
                        tint: Theme.green
                        label: String(desktop.updates.length)
                        visible: desktop.updates.length > 0 && !bar.compact
                        onClicked: root.toggle("system", updatesChip)
                    }
                    Chip {
                        id: systemChip
                        iconSource: Qt.resolvedUrl("icons/cpu.svg")
                        iconLevel: (desktop.stats.cpu ?? 0) / 100
                        iconSize: 22
                        tint: Theme.purple
                        selected: root.page === "system"
                        onClicked: root.toggle("system", systemChip)
                    }
                    Chip {
                        id: netSpeedChip
                        visible: !bar.narrow
                        label: bar.compact ? "" : "↓" + root.formatRate(desktop.stats.net_rx ?? 0)
                            + "  ↑" + root.formatRate(desktop.stats.net_tx ?? 0)
                        tint: Theme.cyan
                        selected: root.page === "system"
                        onClicked: root.toggle("system", netSpeedChip)
                    }
                    Chip {
                        id: noticesChip
                        icon: desktop.notifications.paused ? "󰂛" : "󰂚"
                        tint: desktop.notifications.paused ? Theme.gold : Theme.blue
                        label: desktop.notifications.waiting ? String(desktop.notifications.waiting) : ""
                        selected: root.page === "notifications"
                        onClicked: event => {
                            if (event.button === Qt.RightButton) desktop.send("pause")
                            else root.toggle("notifications", noticesChip)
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
                                onClicked: root.toggle("controls", wifi)
                            }
                            Chip {
                                id: bluetoothChip
                                icon: desktop.adapter?.enabled ? "󰂯" : "󰂲"
                                tint: desktop.adapter?.enabled ? Theme.blue : Theme.muted
                                visible: !!desktop.adapter && !bar.narrow
                                onClicked: root.toggle("controls", bluetoothChip)
                            }
                            Chip {
                                id: volumeChip
                                icon: desktop.volumeIcon
                                tint: desktop.audio?.muted ? Theme.red : Theme.purple
                                label: bar.compact || !desktop.audio || desktop.audio.muted ? "" : desktop.volume + "%"
                                onScrolled: direction => desktop.setVolume(desktop.volume + direction * 5)
                                onClicked: event => {
                                    if (event.button !== Qt.LeftButton && desktop.audio)
                                        desktop.audio.muted = !desktop.audio.muted
                                    else root.toggle("controls", volumeChip)
                                }
                            }
                            Chip {
                                id: brightnessChip
                                icon: "󰃠"
                                tint: Theme.gold
                                visible: desktop.stats.brightness != null && !bar.narrow
                                label: bar.compact ? "" : desktop.brightness + "%"
                                onScrolled: direction => desktop.setBrightness(desktop.brightness + direction * 5)
                                onClicked: root.toggle("controls", brightnessChip)
                            }
                            Chip {
                                id: batteryChip
                                visible: !!desktop.battery?.isPresent
                                icon: desktop.batteryIcon
                                label: (desktop.low ? "Low  " : "") + desktop.charge + "%"
                                tint: desktop.low ? Theme.red : Theme.green
                                background: desktop.low ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.22) : "transparent"
                                onClicked: root.toggle("controls", batteryChip)
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: card
            visible: root.pageReveal > 0
            readonly property real targetWidth: root.shownPage === "wifi" ? 260 : 354
            readonly property real targetHeight: body.implicitHeight + (root.shownPage === "wifi" ? 22 : 36)
            readonly property real startWidth: Math.min(root.anchorW, 64)
            readonly property real startX: Math.max(8, Math.min(bar.width - startWidth - 8,
                root.anchorX - startWidth / 2))
            readonly property real targetX: root.shownPage === "calendar"
                ? Math.round((bar.width - targetWidth) / 2)
                : root.shownPage === "media" ? bar.lip * 2
                : Math.min(bar.trayX, bar.width - bar.lip * 2) - targetWidth
            width: startWidth + (targetWidth - startWidth) * root.pageReveal
            height: targetHeight * root.pageReveal
            x: startX + (targetX - startX) * root.pageReveal
            y: bar.atBottom ? bar.height - bar.depth - height : bar.depth
            readonly property real corner: 8 + 6 * root.pageReveal
            color: "transparent"
            HoverHandler { id: overPopup }
            Loader {
                id: body
                width: Math.max(0, card.targetWidth - 36)
                anchors.centerIn: parent
                active: root.pageReveal > 0 || root.page !== ""
                opacity: root.pageContentReveal
                sourceComponent: {
                    switch (root.shownPage) {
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

    PanelWindow {
        id: brightnessOsd
        anchors { left: true; top: true; bottom: true }
        implicitWidth: 136
        exclusionMode: ExclusionMode.Ignore
        focusable: false
        color: "transparent"
        visible: true
        onWindowConnected: {
            if (desktop.wayland) return
            const win = contentItem.Window.window
            win.flags |= Qt.X11BypassWindowManagerHint | Qt.WindowDoesNotAcceptFocus
            win.title = "Brightness OSD"
        }
        readonly property bool active: root.brightnessOsdReveal > 0.001 || root.brightnessOsdHovered || root.brightnessOsdDragging || root.brightnessOsdShown
        readonly property real reveal: root.brightnessOsdReveal
        readonly property real panelW: 6 + 58 * reveal
        readonly property real panelH: 6 + 334 * reveal
        readonly property real panelX: 0
        readonly property real panelY: Math.round((height - panelH) / 2)
        readonly property real lip: Math.min(16, panelW / 2, panelH / 2)
        readonly property real corner: Math.max(0, Math.min(22, panelW / 2, (panelH - 2 * lip) / 2))
        readonly property real yTop: panelY + lip
        readonly property real yBottom: panelY + panelH - lip
        mask: Region {
            x: 0
            y: brightnessOsd.active ? brightnessOsd.panelY - 2 : Math.round((brightnessOsd.height - 260) / 2)
            width: brightnessOsd.active ? brightnessOsd.panelW + 2 : 32
            height: brightnessOsd.active ? brightnessOsd.panelH + 4 : 260
            radius: brightnessOsd.active ? Math.round(brightnessOsd.corner) : 0
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: Math.min(1, root.brightnessOsdReveal * 4)
            ShapePath {
                fillColor: Theme.base
                strokeColor: Theme.blue
                strokeWidth: 1.5
                startX: brightnessOsd.lip
                startY: brightnessOsd.yTop
                PathLine {
                    x: brightnessOsd.panelW - brightnessOsd.corner
                    y: brightnessOsd.yTop
                }
                PathQuad {
                    controlX: brightnessOsd.panelW; controlY: brightnessOsd.yTop
                    x: brightnessOsd.panelW; y: brightnessOsd.yTop + brightnessOsd.corner
                }
                PathLine {
                    x: brightnessOsd.panelW
                    y: brightnessOsd.yBottom - brightnessOsd.corner
                }
                PathQuad {
                    controlX: brightnessOsd.panelW; controlY: brightnessOsd.yBottom
                    x: brightnessOsd.panelW - brightnessOsd.corner; y: brightnessOsd.yBottom
                }
                PathLine { x: brightnessOsd.lip; y: brightnessOsd.yBottom }
                PathQuad {
                    controlX: 0; controlY: brightnessOsd.yBottom
                    x: -1; y: brightnessOsd.yBottom + brightnessOsd.lip
                }
                PathLine { x: -1; y: brightnessOsd.panelY }
                PathQuad {
                    controlX: 0; controlY: brightnessOsd.yTop
                    x: brightnessOsd.lip; y: brightnessOsd.yTop
                }
            }
        }
        Item {
            x: brightnessOsd.panelX
            y: brightnessOsd.panelY
            width: brightnessOsd.panelW
            height: brightnessOsd.panelH
            opacity: Math.max(0, (root.brightnessOsdReveal - 0.92) / 0.08)
            Column {
                anchors.centerIn: parent
                spacing: 8
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 26
                    text: "󰃠"
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Theme.icons
                    font.pixelSize: 22
                    color: Theme.gold
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 8
                    height: 190
                    radius: 4
                    color: Theme.hover
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: parent.height * Math.min(1, Math.max(0, desktop.brightness / 100))
                        radius: parent.radius
                        color: Theme.gold
                        Behavior on height { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.SizeVerCursor
            onEntered: root.brightnessOsdHovered = true
            onExited: {
                root.brightnessOsdHovered = false
                if (!root.brightnessOsdDragging) root.brightnessOsdShown = false
            }
            onPressed: mouse => {
                if (mouse.button !== Qt.LeftButton) return
                root.brightnessDragStartY = mouse.y
                root.brightnessDragStartValue = desktop.brightness
                root.brightnessOsdDragging = true
                root.brightnessOsdShown = true
                brightnessOsdHideTimer.stop()
            }
            onPositionChanged: mouse => {
                if (!pressed || !root.brightnessOsdDragging) return
                const delta = (root.brightnessDragStartY - mouse.y) / 140 * 100
                desktop.setBrightness(Math.round(root.brightnessDragStartValue + delta))
            }
            onReleased: mouse => {
                if (mouse.button !== Qt.LeftButton) return
                root.brightnessOsdDragging = false
                brightnessOsdHideTimer.restart()
            }
            onCanceled: {
                root.brightnessOsdDragging = false
                brightnessOsdHideTimer.restart()
            }
        }
    }

    PanelWindow {
        id: osd
        anchors { right: true; top: true; bottom: true }
        implicitWidth: 136
        exclusionMode: ExclusionMode.Ignore
        focusable: false
        color: "transparent"
        visible: true
        onWindowConnected: {
            if (desktop.wayland) return
            const win = contentItem.Window.window
            win.flags |= Qt.X11BypassWindowManagerHint | Qt.WindowDoesNotAcceptFocus
            win.title = "Volume OSD"
        }
        readonly property bool active: root.volumeOsdReveal > 0.001 || root.volumeOsdHovered || root.volumeOsdDragging || root.volumeOsdShown
        readonly property real reveal: root.volumeOsdReveal
        readonly property real panelW: 6 + 58 * reveal
        readonly property real panelH: 6 + 334 * reveal
        readonly property real panelX: width - panelW
        readonly property real panelY: Math.round((height - panelH) / 2)
        readonly property real lip: Math.min(16, panelW / 2, panelH / 2)
        readonly property real corner: Math.max(0, Math.min(22, panelW / 2, (panelH - 2 * lip) / 2))
        mask: Region {
            x: osd.active ? Math.max(0, osd.panelX - 2) : osd.width - 32
            y: osd.active ? osd.panelY - 2 : Math.round((osd.height - 260) / 2)
            width: osd.active ? osd.panelW + 4 : 32
            height: osd.active ? osd.panelH + 4 : 260
            radius: osd.active ? Math.round(osd.corner) : 0
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: Math.min(1, root.volumeOsdReveal * 4)
            ShapePath {
                fillColor: Theme.base
                strokeColor: Theme.blue
                strokeWidth: 1.5
                startX: osd.panelX + osd.corner
                startY: osd.panelY + osd.lip
                PathLine { x: osd.width - osd.lip; y: osd.panelY + osd.lip }
                PathQuad {
                    controlX: osd.width; controlY: osd.panelY + osd.lip
                    x: osd.width + 1; y: osd.panelY
                }
                PathLine { x: osd.width + 1; y: osd.panelY + osd.panelH }
                PathQuad {
                    controlX: osd.width; controlY: osd.panelY + osd.panelH - osd.lip
                    x: osd.width - osd.lip; y: osd.panelY + osd.panelH - osd.lip
                }
                PathLine { x: osd.panelX + osd.corner; y: osd.panelY + osd.panelH - osd.lip }
                PathQuad {
                    controlX: osd.panelX; controlY: osd.panelY + osd.panelH - osd.lip
                    x: osd.panelX; y: osd.panelY + osd.panelH - osd.lip - osd.corner
                }
                PathLine { x: osd.panelX; y: osd.panelY + osd.lip + osd.corner }
                PathQuad {
                    controlX: osd.panelX; controlY: osd.panelY + osd.lip
                    x: osd.panelX + osd.corner; y: osd.panelY + osd.lip
                }
            }
        }
        Item {
            x: osd.panelX
            y: osd.panelY
            width: osd.panelW
            height: osd.panelH
            opacity: Math.max(0, (root.volumeOsdReveal - 0.92) / 0.08)
            Column {
                anchors.centerIn: parent
                spacing: 8
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 26
                    text: desktop.muted ? "󰝟" : desktop.volumeIcon
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Theme.icons
                    font.pixelSize: 22
                    color: desktop.muted ? Theme.red : Theme.purple
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 8
                    height: 190
                    radius: 4
                    color: Theme.hover
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: parent.height * Math.min(1, Math.max(0, desktop.volume / 100))
                        radius: parent.radius
                        color: desktop.muted ? Theme.red : Theme.purple
                        Behavior on height { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.SizeVerCursor
            onEntered: root.volumeOsdHovered = true
            onExited: {
                root.volumeOsdHovered = false
                if (!root.volumeOsdDragging) root.volumeOsdShown = false
            }
            onPressed: mouse => {
                if (mouse.button !== Qt.LeftButton) return
                root.volumeDragStartY = mouse.y
                root.volumeDragStartValue = desktop.volume
                root.volumeOsdDragging = true
                root.volumeOsdShown = true
                volumeOsdHideTimer.stop()
            }
            onPositionChanged: mouse => {
                if (!pressed || !root.volumeOsdDragging) return
                const delta = (root.volumeDragStartY - mouse.y) / 140 * 100
                desktop.setVolume(Math.round(root.volumeDragStartValue + delta))
            }
            onReleased: mouse => {
                if (mouse.button !== Qt.LeftButton) return
                root.volumeOsdDragging = false
                volumeOsdHideTimer.restart()
            }
            onCanceled: {
                root.volumeOsdDragging = false
                volumeOsdHideTimer.restart()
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
        onTriggered: if (wifi.hovered) {
            root.anchorAt(wifi)
            root.page = "wifi"
        }
    }
    Connections {
        target: wifi
        function onHoveredChanged() {
            if (!wifi.hovered && root.page === "wifi") root.page = ""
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
