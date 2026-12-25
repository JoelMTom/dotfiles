import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

ShellRoot {
    id: wall

    readonly property bool wayland: String(Quickshell.env("WAYLAND_DISPLAY") || "").length > 0
        || String(Quickshell.env("XDG_SESSION_TYPE") || "").toLowerCase() === "wayland"
    property var stats: ({
        cpu: 0, memory: 0, total: 0, disk: 0, free: 0, uptime: 0, load: 0,
        temp: null, brightness: null, battery: null, charging: false,
        net_rx: 0, net_tx: 0, hostname: "", fullscreen: false
    })
    property real phase: 0
    property var netNodes: []
    property string gateway: ""
    property string edgeAnimation: "off"
    readonly property string edgeConfigPath: Theme.configHome + "/quickshell-edge.json"
    readonly property bool paused: stats.fullscreen === true

    function syncEdge() {
        let value = "off"
        try {
            const data = JSON.parse(edgeConfig.text())
            if (data && typeof data.animation === "string")
                value = data.animation
        } catch (e) {
        }
        if (["off", "pulse", "comet", "aurora"].indexOf(value) === -1)
            value = "off"
        wall.edgeAnimation = value
    }
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property real progress: player && player.length > 0
        ? Math.min(1, Math.max(0, (player.position ?? 0) / player.length)) : 0
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function rate(kbps) {
        const value = Math.max(0, Number(kbps) || 0)
        if (value >= 1024) return (value / 1024).toFixed(1) + "M"
        if (value >= 100) return Math.round(value) + "K"
        if (value >= 10) return value.toFixed(0) + "K"
        return value.toFixed(1) + "K"
    }

    Process {
        id: bridge
        command: ["python", "-u", Quickshell.shellPath("metrics.py")]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    const data = JSON.parse(line)
                    wall.stats = data
                    if (Array.isArray(data.net_nodes))
                        wall.netNodes = data.net_nodes
                    if (typeof data.gateway === "string")
                        wall.gateway = data.gateway
                } catch (e) {
                }
            }
        }
        onExited: Qt.quit()
    }

    FileView {
        id: edgeConfig
        path: wall.edgeConfigPath
        blockLoading: true
        watchChanges: true
        atomicWrites: true
        printErrors: false
        onLoaded: wall.syncEdge()
        onTextChanged: wall.syncEdge()
        onFileChanged: edgeConfig.reload()
    }

    Timer {
        interval: 40
        repeat: true
        running: !wall.paused
        onTriggered: wall.phase = (wall.phase + 0.040) % 1000
    }

    PanelWindow {
        id: panel
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: false
        focusable: false
        color: "transparent"

        readonly property real sw: width
        readonly property real sh: height
        readonly property real scale: Math.min(sw / 1920, sh / 1080)
        readonly property real margin: Math.max(28, sw * 0.055)

        onWindowConnected: {
            if (wall.wayland) return
            const win = contentItem.Window.window
            win.flags |= Qt.X11BypassWindowManagerHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnBottomHint
            win.title = "Tokyo wallpaper"
            if (win.lower) win.lower()
        }

        Item {
            id: scene
            anchors.fill: parent
            clip: true

            Rectangle {
                anchors.fill: parent
                color: Theme.base
            }

            ShaderEffect {
                id: metaball
                anchors.fill: parent
                property real uTime: wall.phase
                property vector2d uResolution: Qt.vector2d(width, height)
                property color uBase: Theme.base
                property color uSurface: Theme.surface
                property color uText: Theme.text
                property color uBlue: Theme.blue
                property color uPurple: Theme.purple
                property color uCyan: Theme.cyan
                property color uGreen: Theme.green
                property color uGold: Theme.gold
                property color uLine: Theme.line
                fragmentShader: Qt.resolvedUrl("metaball.qsb")
            }

            // Subtle static grid over the metaballs
            Repeater {
                model: 11
                delegate: Rectangle {
                    required property int index
                    x: scene.width * (index + 1) / 12
                    y: 0
                    width: 1
                    height: scene.height
                    color: Theme.line
                    opacity: 0.045
                }
            }
            Repeater {
                model: 6
                delegate: Rectangle {
                    required property int index
                    x: 0
                    y: scene.height * (index + 1) / 7
                    width: scene.width
                    height: 1
                    color: Theme.line
                    opacity: 0.045
                }
            }

            // Header
            Row {
                x: panel.margin
                y: 34 * panel.scale
                spacing: 10
                Rectangle {
                    width: 8
                    height: 8
                    radius: 4
                    anchors.verticalCenter: parent.verticalCenter
                    color: wall.paused ? Theme.gold : Theme.green
                }
                Text {
                    text: wall.stats.hostname ? wall.stats.hostname.toUpperCase() + "  //  DESKTOP" : "DESKTOP"
                    font.family: Theme.font
                    font.pixelSize: Math.max(11, 13 * panel.scale)
                    font.letterSpacing: 2
                    color: Theme.muted
                }
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: panel.margin
                y: 34 * panel.scale
                text: wall.paused ? "PAUSED  ·  FULLSCREEN" : (Theme.themeNames[Theme.current] || Theme.current).toUpperCase() + "  ·  LIVE"
                font.family: Theme.font
                font.pixelSize: Math.max(11, 13 * panel.scale)
                font.letterSpacing: 2
                color: wall.paused ? Theme.gold : Theme.cyan
            }

            // Clock and date
            Column {
                x: panel.margin
                y: panel.sh * 0.19
                spacing: 6 * panel.scale
                Text {
                    text: Qt.formatTime(clock.date, "HH:mm")
                    font.family: Theme.font
                    font.pixelSize: Math.round(142 * panel.scale)
                    font.bold: true
                    color: Theme.text
                }
                Text {
                    text: Qt.formatDate(clock.date, "dddd, dd MMMM yyyy")
                    font.family: Theme.font
                    font.pixelSize: Math.round(25 * panel.scale)
                    font.letterSpacing: 1.5
                    color: Theme.text
                    opacity: 0.86
                }
                Item { width: 1; height: 10 * panel.scale }
                Rectangle {
                    width: statsRow.implicitWidth + 24 * panel.scale
                    height: Math.round(34 * panel.scale)
                    radius: 10
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.62)
                    border.width: 1
                    border.color: Qt.rgba(Theme.line.r, Theme.line.g, Theme.line.b, 0.8)

                    Row {
                        id: statsRow
                        anchors.centerIn: parent
                        spacing: 9 * panel.scale
                        Text {
                            text: "󰍹"
                            font.family: Theme.icons
                            font.pixelSize: Math.round(17 * panel.scale)
                            color: Theme.cyan
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "load " + (wall.stats.load ?? 0).toFixed(2).replace(/^0/, "")
                                + "   uptime " + Math.floor((wall.stats.uptime ?? 0) / 60) + "h "
                                + String((wall.stats.uptime ?? 0) % 60).padStart(2, "0") + "m"
                            font.family: Theme.font
                            font.pixelSize: Math.round(15 * panel.scale)
                            color: Theme.text
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }

            // Network traffic graph
            Rectangle {
                id: netPanel
                x: panel.margin
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 44 * panel.scale
                width: Math.round(560 * panel.scale)
                height: Math.round(220 * panel.scale)
                radius: 18
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.72)
                border.width: 1
                border.color: Theme.line
                clip: true

                Text {
                    x: 20
                    y: 15
                    text: "NETWORK TOPOLOGY"
                    font.family: Theme.font
                    font.pixelSize: Math.round(14 * panel.scale)
                    font.letterSpacing: 2.0
                    color: Theme.muted
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 20
                    y: 13
                    text: "↓" + wall.rate(wall.stats.net_rx ?? 0) + "  ↑" + wall.rate(wall.stats.net_tx ?? 0)
                    font.family: Theme.font
                    font.pixelSize: Math.round(16 * panel.scale)
                    color: Theme.cyan
                }

                Canvas {
                    id: netGraph
                    x: 20
                    y: 44
                    width: parent.width - 40
                    height: parent.height - 60
                    property var graphNodes: wall.netNodes
                    property string gatewayIp: wall.gateway
                    property real pulse: 0
                    property var physics: []
                    readonly property real uiScale: panel.scale * 1.6

                    onGraphNodesChanged: {
                        syncTopology()
                        requestPaint()
                    }
                    onGatewayIpChanged: requestPaint()
                    onWidthChanged: {
                        syncTopology()
                        requestPaint()
                    }
                    onHeightChanged: requestPaint()

                    function nodeColorIndex(id) {
                        let value = 0
                        for (let i = 0; i < id.length; i++)
                            value = (value * 31 + id.charCodeAt(i)) % 3
                        return value
                    }

                    function syncTopology() {
                        const s = uiScale
                        const w = width
                        const h = height
                        const old = {}
                        for (let i = 0; i < physics.length; i++)
                            old[physics[i].id] = physics[i]

                        const desired = [
                            { id: "local", kind: "local", label: "LOCAL", connections: 1 },
                            { id: "gateway", kind: "gateway", label: "GW", connections: 1 }
                        ]
                        for (let i = 0; i < graphNodes.length; i++) {
                            const n = graphNodes[i]
                            desired.push({
                                id: "remote:" + n.ip,
                                kind: "remote",
                                label: String(n.host || n.ip || ""),
                                rx: n.rx || 0,
                                tx: n.tx || 0,
                                ip: n.ip || "",
                                connections: n.connections || 1
                            })
                        }

                        const next = []
                        let gatewayNode = null
                        let remoteIndex = 0
                        for (let i = 0; i < desired.length; i++) {
                            const item = desired[i]
                            let node = old[item.id]
                            if (node) {
                                node.rx = item.rx || node.rx || 0
                                node.tx = item.tx || node.tx || 0
                                node.connections = item.connections || node.connections || 1
                                node.label = item.label
                                node.ip = item.ip || node.ip || ""
                            } else {
                                node = {
                                    id: item.id,
                                    kind: item.kind,
                                    label: item.label,
                                    ip: item.ip || "",
                                    rx: item.rx || 0,
                                    tx: item.tx || 0,
                                    connections: item.connections || 1,
                                    colorIndex: nodeColorIndex(item.id),
                                    x: w * 0.5,
                                    y: h / 2,
                                    vx: 0,
                                    vy: 0
                                }
                                if (item.kind === "local") {
                                    node.x = w * 0.40 + 12 * s
                                    node.y = h / 2
                                } else if (item.kind === "gateway") {
                                    node.x = w * 0.50
                                    node.y = h / 2
                                } else {
                                    const angle = remoteIndex * 2.094395 + 0.35
                                    node.x = w * 0.56 + Math.cos(angle) * 24 * s
                                    node.y = h / 2 + Math.sin(angle) * 18 * s
                                    node.vx = Math.cos(angle) * 1.2 * s
                                    node.vy = Math.sin(angle) * 1.0 * s
                                }
                                remoteIndex += item.kind === "remote" ? 1 : 0
                            }
                            if (item.kind === "gateway")
                                gatewayNode = node
                            next.push(node)
                        }
                        physics = next
                    }

                    function stepPhysics() {
                        const nodes = physics
                        if (!nodes || nodes.length === 0)
                            return
                        const s = uiScale
                        const w = width
                        const h = height
                        const forces = []
                        let localIndex = -1
                        let gatewayIndex = -1
                        for (let i = 0; i < nodes.length; i++) {
                            forces.push({ x: 0, y: 0 })
                            if (nodes[i].kind === "local") localIndex = i
                            if (nodes[i].kind === "gateway") gatewayIndex = i
                        }

                        const centerX = w * 0.5
                        const centerY = h * 0.5
                        const boundL = 18 * s
                        const boundR = w - 18 * s
                        const boundT = 10 * s
                        const boundB = h - 20 * s

                        for (let i = 0; i < nodes.length; i++) {
                            const node = nodes[i]

                            // Soft central gravity
                            forces[i].x += (centerX - node.x) * 0.0026
                            forces[i].y += (centerY - node.y) * 0.0034

                            // Soft boundary gravity
                            if (node.x < boundL) forces[i].x += (boundL - node.x) * 0.055
                            if (node.x > boundR) forces[i].x -= (node.x - boundR) * 0.055
                            if (node.y < boundT) forces[i].y += (boundT - node.y) * 0.055
                            if (node.y > boundB) forces[i].y -= (node.y - boundB) * 0.055

                            // Subtle organic drift
                            const seed = node.colorIndex + (node.id.length % 7)
                            forces[i].x += Math.sin(pulse * 0.8 + seed * 1.3) * 0.035 * s
                            forces[i].y += Math.cos(pulse * 0.65 + seed * 1.7) * 0.035 * s
                        }

                        // Link forces: springs pull both endpoints together.
                        function applyLink(aIndex, bIndex, rest, strength) {
                            if (aIndex < 0 || bIndex < 0) return
                            const a = nodes[aIndex]
                            const b = nodes[bIndex]
                            let dx = b.x - a.x
                            let dy = b.y - a.y
                            let dist = Math.sqrt(dx * dx + dy * dy)
                            if (dist < 0.001) {
                                dx = 0.001
                                dy = 0
                                dist = 0.001
                            }
                            const ux = dx / dist
                            const uy = dy / dist
                            const force = (dist - rest) * strength
                            forces[aIndex].x += ux * force
                            forces[aIndex].y += uy * force
                            forces[bIndex].x -= ux * force
                            forces[bIndex].y -= uy * force
                        }

                        // Fewer nodes => longer links; more nodes => shorter links.
                        const countFactor = Math.max(0.9, 1.55 - 0.17 * (nodes.length - 2))
                        if (localIndex >= 0 && gatewayIndex >= 0)
                            applyLink(localIndex, gatewayIndex, 66 * s * countFactor, 0.026)
                        for (let i = 0; i < nodes.length; i++) {
                            if (nodes[i].kind === "remote" && gatewayIndex >= 0)
                                applyLink(i, gatewayIndex, 64 * s * countFactor, 0.028)
                        }

                        // Strong repulsion between all pairs of nodes.
                        for (let i = 0; i < nodes.length; i++) {
                            for (let j = i + 1; j < nodes.length; j++) {
                                let dx = nodes[i].x - nodes[j].x
                                let dy = nodes[i].y - nodes[j].y
                                let dist = Math.sqrt(dx * dx + dy * dy)
                                if (dist < 0.001) {
                                    dx = 0.5
                                    dy = 0.5
                                    dist = Math.sqrt(0.5)
                                }
                                const minDist = ((nodes[i].kind === "gateway" || nodes[j].kind === "gateway")
                                    ? 34 : 31) * s
                                if (dist < minDist) {
                                    const force = ((minDist - dist) / minDist) * 3.0
                                    const ux = dx / dist
                                    const uy = dy / dist
                                    forces[i].x += ux * force
                                    forces[i].y += uy * force
                                    forces[j].x -= ux * force
                                    forces[j].y -= uy * force
                                }
                            }
                        }

                        for (let i = 0; i < nodes.length; i++) {
                            const node = nodes[i]
                            if (node.kind === "gateway") {
                                node.x = centerX
                                node.y = centerY
                                node.vx = 0
                                node.vy = 0
                                continue
                            }
                            node.vx = (node.vx + forces[i].x) * 0.84
                            node.vy = (node.vy + forces[i].y) * 0.84
                            const maxV = 3.2 * s
                            node.vx = Math.max(-maxV, Math.min(maxV, node.vx))
                            node.vy = Math.max(-maxV, Math.min(maxV, node.vy))
                            node.x = Math.max(boundL, Math.min(boundR, node.x + node.vx))
                            node.y = Math.max(boundT, Math.min(boundB, node.y + node.vy))
                        }
                    }

                    function drawNode(ctx, node, color, label, s) {
                        const speedNorm = Math.min(1, ((node.rx || 0) + (node.tx || 0)) / 512)
                        let baseRadius = node.kind === "gateway" ? 5.2
                            : node.kind === "local" ? 4.4
                            : 3.4 + 2.1 * Math.sqrt(speedNorm)
                                + 0.4 * Math.min(3, Math.max(0, (node.connections || 1) - 1))
                        const breathe = 0.92 + 0.08 * Math.sin(pulse * 2.2 + node.x * 0.05)
                        const r = baseRadius * s * breathe

                        // Soft Obsidian-style glow
                        ctx.fillStyle = color
                        ctx.globalAlpha = 0.055
                        ctx.beginPath()
                        ctx.arc(node.x, node.y, r * 2.7, 0, Math.PI * 2)
                        ctx.fill()
                        ctx.globalAlpha = 0.11
                        ctx.beginPath()
                        ctx.arc(node.x, node.y, r * 1.6, 0, Math.PI * 2)
                        ctx.fill()
                        ctx.globalAlpha = 1

                        ctx.beginPath()
                        ctx.arc(node.x, node.y, r, 0, Math.PI * 2)
                        ctx.fill()

                        const ringPulse = 0.5 + 0.5 * Math.sin(pulse * 3.0 + node.x * 0.03)
                        ctx.strokeStyle = color
                        ctx.globalAlpha = 0.16 + 0.18 * ringPulse
                        ctx.lineWidth = 1.1 * s
                        ctx.beginPath()
                        ctx.arc(node.x, node.y, r + (2.2 + 2.4 * ringPulse) * s, 0, Math.PI * 2)
                        ctx.stroke()
                        ctx.globalAlpha = 1

                        if (label) {
                            ctx.fillStyle = "rgba(" + Math.round(Theme.text.r * 255) + ","
                                + Math.round(Theme.text.g * 255) + ","
                                + Math.round(Theme.text.b * 255) + ",0.84)"
                            ctx.font = Math.round(Math.max(8, 8.5 * s))
                                + "px 'JetBrainsMono Nerd Font'"
                            ctx.textAlign = "center"
                            ctx.textBaseline = "top"
                            const textWidth = ctx.measureText(label).width
                            let labelX = node.x
                            if (labelX - textWidth / 2 < 2)
                                labelX = textWidth / 2 + 2
                            if (labelX + textWidth / 2 > width - 2)
                                labelX = width - textWidth / 2 - 2
                            ctx.fillText(label, labelX, node.y + r + 2 * s)
                        }
                    }

                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        const nodes = physics
                        if (!nodes || nodes.length === 0)
                            return
                        const s = uiScale

                        function rgba(c, a) {
                            return "rgba(" + Math.round(c.r * 255) + ","
                                + Math.round(c.g * 255) + ","
                                + Math.round(c.b * 255) + "," + a + ")"
                        }
                        const cyan = rgba(Theme.cyan, 0.9)
                        const blue = rgba(Theme.blue, 0.95)
                        const colors = [
                            rgba(Theme.purple, 0.9),
                            rgba(Theme.green, 0.9),
                            rgba(Theme.gold, 0.9)
                        ]
                        const pulseColor = rgba(Theme.text, 0.65)
                        const incomingColor = rgba(Theme.cyan, 0.95)
                        const outgoingColor = rgba(Theme.purple, 0.95)
                        const muted = rgba(Theme.muted, 0.9)

                        let local = null
                        let gateway = null
                        const remotes = []
                        for (let i = 0; i < nodes.length; i++) {
                            if (nodes[i].kind === "local") local = nodes[i]
                            else if (nodes[i].kind === "gateway") gateway = nodes[i]
                            else remotes.push(nodes[i])
                        }
                        if (!local || !gateway)
                            return

                        const totalSpeed = (wall.stats.net_rx || 0) + (wall.stats.net_tx || 0)
                        let maxSpeed = 64
                        for (let i = 0; i < remotes.length; i++) {
                            maxSpeed = Math.max(maxSpeed,
                                (remotes[i].rx || 0) + (remotes[i].tx || 0))
                        }
                        maxSpeed = Math.max(64, maxSpeed, totalSpeed) * 1.15
                        function norm(value) {
                            const v = Math.max(0, Number(value) || 0)
                            return Math.sqrt(Math.min(1, v / maxSpeed))
                        }
                        ctx.lineCap = "round"
                        const totalNorm = norm(totalSpeed)
                        const totalRxNorm = norm(wall.stats.net_rx || 0)
                        const totalTxNorm = norm(wall.stats.net_tx || 0)
                        ctx.strokeStyle = cyan
                        ctx.lineWidth = Math.max(1 * s, (0.9 + 5.2 * totalNorm) * s)
                        ctx.beginPath()
                        ctx.moveTo(local.x, local.y)
                        ctx.lineTo(gateway.x, gateway.y)
                        ctx.stroke()

                        // Outgoing traffic: local -> gateway
                        const outP = (pulse * (0.18 + 0.5 * totalTxNorm) + 0.05) % 1
                        ctx.fillStyle = outgoingColor
                        ctx.beginPath()
                        ctx.arc(local.x + (gateway.x - local.x) * outP,
                            local.y + (gateway.y - local.y) * outP,
                            (1.3 + 1.2 * totalTxNorm) * s, 0, Math.PI * 2)
                        ctx.fill()

                        // Incoming traffic: gateway -> local
                        const inP = 1 - ((pulse * (0.18 + 0.5 * totalRxNorm) + 0.27) % 1)
                        ctx.fillStyle = incomingColor
                        ctx.beginPath()
                        ctx.arc(local.x + (gateway.x - local.x) * inP,
                            local.y + (gateway.y - local.y) * inP,
                            (1.3 + 1.2 * totalRxNorm) * s, 0, Math.PI * 2)
                        ctx.fill()

                        for (let i = 0; i < remotes.length; i++) {
                            const node = remotes[i]
                            const speed = (node.rx || 0) + (node.tx || 0)
                            const n = norm(speed)
                            const color = colors[node.colorIndex % colors.length]
                            ctx.strokeStyle = color
                            ctx.lineWidth = Math.max(0.8 * s, (0.8 + 5.2 * n) * s)
                            ctx.beginPath()
                            ctx.moveTo(gateway.x, gateway.y)
                            ctx.lineTo(node.x, node.y)
                            ctx.stroke()

                            // Outgoing traffic: gateway -> remote
                            const txNorm = norm(node.tx || 0)
                            const outT = (pulse * (0.16 + 0.52 * txNorm) + i * 0.33) % 1
                            ctx.fillStyle = outgoingColor
                            ctx.beginPath()
                            ctx.arc(gateway.x + (node.x - gateway.x) * outT,
                                gateway.y + (node.y - gateway.y) * outT,
                                (1.2 + 1.4 * txNorm) * s, 0, Math.PI * 2)
                            ctx.fill()

                            // Incoming traffic: remote -> gateway
                            const rxNorm = norm(node.rx || 0)
                            const inT = 1 - ((pulse * (0.16 + 0.52 * rxNorm) + i * 0.41 + 0.23) % 1)
                            ctx.fillStyle = incomingColor
                            ctx.beginPath()
                            ctx.arc(gateway.x + (node.x - gateway.x) * inT,
                                gateway.y + (node.y - gateway.y) * inT,
                                (1.2 + 1.4 * rxNorm) * s, 0, Math.PI * 2)
                            ctx.fill()
                        }

                        drawNode(ctx, local, cyan, "LOCAL", s)
                        drawNode(ctx, gateway, blue, "GW", s)

                        for (let i = 0; i < remotes.length; i++) {
                            const node = remotes[i]
                            const color = colors[node.colorIndex % colors.length]
                            let label = String(node.label || "")
                            if (label.length > 16)
                                label = "…" + label.slice(-15)
                            drawNode(ctx, node, color, label, s)
                        }

                        if (remotes.length === 0) {
                            ctx.fillStyle = muted
                            ctx.font = Math.round(Math.max(8, 8.5 * s))
                                + "px 'JetBrainsMono Nerd Font'"
                            ctx.textAlign = "right"
                            ctx.textBaseline = "middle"
                            ctx.fillText("no external connections", width, height / 2)
                        }
                    }
                }

                Timer {
                    interval: 50
                    repeat: true
                    running: !wall.paused
                    onTriggered: {
                        netGraph.pulse = (netGraph.pulse + 0.05) % 1000
                        netGraph.stepPhysics()
                        netGraph.requestPaint()
                    }
                }
            }

            // System panel
            Rectangle {
                id: sysPanel
                x: panel.sw - width - panel.margin
                y: panel.sh * 0.17
                width: Math.round(340 * panel.scale)
                height: Math.round(360 * panel.scale)
                radius: 16
                clip: true
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.78)
                border.width: 1
                border.color: Theme.line

                Column {
                    anchors.fill: parent
                    anchors.margins: Math.round(20 * panel.scale)
                    spacing: Math.round(8 * panel.scale)

                    Item {
                        width: parent.width
                        height: Math.round(22 * panel.scale)
                        Text {
                            text: "SYSTEM"
                            font.family: Theme.font
                            font.pixelSize: Math.round(12 * panel.scale)
                            font.letterSpacing: 1.8
                            font.bold: true
                            color: Theme.muted
                        }
                        Text {
                            anchors.right: parent.right
                            width: parent.width * 0.55
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideRight
                            text: wall.stats.charging ? "⚡ charging" : (wall.stats.battery !== null ? "battery " + wall.stats.battery + "%" : "")
                            font.family: Theme.font
                            font.pixelSize: Math.round(12 * panel.scale)
                            color: wall.stats.charging ? Theme.green : Theme.muted
                        }
                    }
                    StatRow {
                        width: parent.width
                        uiScale: panel.scale
                        label: "CPU"
                        detail: Math.round(wall.stats.cpu ?? 0) + "%"
                        value: (wall.stats.cpu ?? 0) / 100
                        tint: Theme.blue
                    }
                    StatRow {
                        width: parent.width
                        uiScale: panel.scale
                        label: "MEMORY"
                        detail: (wall.stats.memory ?? 0).toFixed(1) + " / " + (wall.stats.total ?? 0).toFixed(1) + " GiB"
                        value: (wall.stats.total ?? 0) > 0 ? (wall.stats.memory ?? 0) / wall.stats.total : 0
                        tint: Theme.purple
                    }
                    StatRow {
                        width: parent.width
                        uiScale: panel.scale
                        label: "DISK"
                        detail: Math.round((wall.stats.disk ?? 0) * 100) + "% used"
                        value: wall.stats.disk ?? 0
                        tint: Theme.cyan
                    }
                    StatRow {
                        width: parent.width
                        uiScale: panel.scale
                        label: "TEMPERATURE"
                        detail: wall.stats.temp !== null ? wall.stats.temp + " °C" : "--"
                        value: wall.stats.temp !== null ? Math.max(0, Math.min(1, (wall.stats.temp - 25) / 70)) : 0
                        tint: (wall.stats.temp ?? 0) > 80 ? Theme.red : Theme.gold
                    }
                    StatRow {
                        width: parent.width
                        uiScale: panel.scale
                        label: "NETWORK"
                        detail: "↓ " + (wall.stats.net_rx ?? 0) + "  ↑ " + (wall.stats.net_tx ?? 0) + " KB/s"
                        value: Math.min(1, ((wall.stats.net_rx ?? 0) + (wall.stats.net_tx ?? 0)) / 512)
                        tint: Theme.green
                    }
                    StatRow {
                        width: parent.width
                        uiScale: panel.scale
                        label: "BRIGHTNESS"
                        detail: (wall.stats.brightness ?? "--") + "%"
                        value: (wall.stats.brightness ?? 0) / 100
                        tint: Theme.green
                    }
                }
            }

            // Media panel
            Rectangle {
                id: mediaPanel
                x: panel.sw - width - panel.margin
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 44 * panel.scale
                width: Math.round(340 * panel.scale)
                height: Math.round(128 * panel.scale)
                radius: 16
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.78)
                border.width: 1
                border.color: Theme.line

                Column {
                    anchors.fill: parent
                    anchors.margins: Math.round(20 * panel.scale)
                    spacing: Math.round(8 * panel.scale)
                    Text {
                        text: wall.player ? "NOW PLAYING  ·  " + (wall.player.identity || "") : "NOW PLAYING"
                        font.family: Theme.font
                        font.pixelSize: Math.round(11 * panel.scale)
                        font.letterSpacing: 1.5
                        color: Theme.muted
                    }
                    Text {
                        width: parent.width
                        text: wall.player ? (wall.player.trackTitle || "Unknown track") : "No media playing"
                        font.family: Theme.font
                        font.pixelSize: Math.round(16 * panel.scale)
                        font.bold: true
                        color: wall.player ? Theme.text : Theme.muted
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: wall.player ? (wall.player.trackArtist || "") : "Play something to show it here"
                        font.family: Theme.font
                        font.pixelSize: Math.round(12 * panel.scale)
                        color: Theme.muted
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        width: parent.width
                        height: 4
                        radius: 2
                        color: Theme.hover
                        Rectangle {
                            width: parent.width * wall.progress
                            height: parent.height
                            radius: parent.radius
                            color: Theme.purple
                        }
                    }
                }
            }

            // Ambient rings tied to CPU and battery
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: panel.margin + 80 * panel.scale
                y: panel.sh * 0.47
                width: Math.round(190 * panel.scale)
                height: width
                radius: width / 2
                color: "transparent"
                border.width: Math.max(1, Math.round(2 * panel.scale))
                border.color: Theme.blue
                opacity: 0.16 + 0.22 * (wall.stats.cpu ?? 0) / 100
                scale: 0.92 + 0.08 * Math.sin(wall.phase * 0.9)
            }
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: panel.margin + 120 * panel.scale
                y: panel.sh * 0.50
                width: Math.round(110 * panel.scale)
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: wall.stats.charging ? Theme.green : Theme.purple
                opacity: 0.25
                scale: 0.95 + 0.10 * Math.sin(wall.phase * 0.7 + 1.2)
            }
        }
    }

    PanelWindow {
        id: edgeOverlay
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        aboveWindows: true
        focusable: false
        visible: wall.edgeAnimation !== "off"
        mask: Region {
            x: 0
            y: 0
            width: 0
            height: 0
        }
        onWindowConnected: {
            if (wall.wayland) return
            const win = contentItem.Window.window
            win.flags |= Qt.X11BypassWindowManagerHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
            win.title = "Edge overlay"
        }

        Item {
            anchors.fill: parent

            EdgePulse {
                anchors.fill: parent
                visible: wall.edgeAnimation === "pulse"
                color: Theme.cyan
                pulse: 0.30 + 0.70 * (0.5 + 0.5 * Math.sin(wall.phase * 1.6))
            }

            EdgeComet {
                anchors.fill: parent
                visible: wall.edgeAnimation === "comet"
                phase: wall.phase
                speed: 0.16
                color: Theme.cyan
            }

            EdgeComet {
                anchors.fill: parent
                visible: wall.edgeAnimation === "aurora"
                phase: wall.phase
                speed: 0.15
                offset: 0.0
                color: Theme.blue
            }
            EdgeComet {
                anchors.fill: parent
                visible: wall.edgeAnimation === "aurora"
                phase: wall.phase
                speed: 0.15
                offset: 0.333
                color: Theme.cyan
            }
            EdgeComet {
                anchors.fill: parent
                visible: wall.edgeAnimation === "aurora"
                phase: wall.phase
                speed: 0.15
                offset: 0.666
                color: Theme.purple
            }
        }
    }
}
