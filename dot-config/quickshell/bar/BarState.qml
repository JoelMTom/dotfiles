import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

Scope {
    id: state
    readonly property bool hyprland: String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "").length > 0
        || String(Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase().includes("hyprland")
    readonly property bool wayland: String(Quickshell.env("WAYLAND_DISPLAY") || "").length > 0
        || String(Quickshell.env("XDG_SESSION_TYPE") || "").toLowerCase() === "wayland"
    property var wm: ({ hidden: true })
    property var stats: ({})
    property var notifications: ({ paused: null, waiting: 0, history: [] })
    property var updates: []
    property bool updateFailed: false
    readonly property bool checking: packages.running
    readonly property date today: clock.date
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property int volume: Math.min(100, Math.max(0, Math.round((audio?.volume ?? 0) * 100)))
    readonly property bool muted: audio?.muted ?? false
    Connections {
        target: state.audio
        function onVolumeChanged() {
            if (state.audio && state.audio.volume > 1)
                state.audio.volume = 1
        }
    }
    readonly property string volumeIcon: !audio || muted || volume === 0 ? "󰝟" : volume < 50 ? "󰖀" : "󰕾"
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var network: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property bool wireless: Networking.wifiEnabled
    readonly property string wifiIcon: !wireless ? "󰤭" : !network ? "󰤯"
        : ["󰤟", "󰤢", "󰤥", "󰤨"][Math.min(3, Math.floor(network.signalStrength * 4))]
    readonly property var battery: UPower.displayDevice
    readonly property int charge: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    readonly property bool low: battery?.isPresent && UPower.onBattery && charge <= 15
    readonly property string batteryIcon: charging ? "󰂄"
        : ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"][Math.round(charge / 10)]

    SystemClock { id: clock; precision: SystemClock.Minutes }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    function send(line) { if (bridge.running) bridge.write(line + "\n") }
    function setVolume(value) {
        if (audio) audio.volume = Math.min(1, Math.max(0, value / 100))
    }
    function toggleWifi() { Networking.wifiEnabled = !wireless }
    function refreshUpdates() { if (!packages.running) packages.running = true }

    // Coalesce wheel and drag events so a slow backlight write cannot undo a newer one.
    property int requested: -1
    readonly property int brightness: requested >= 0 ? requested : (stats.brightness ?? 0)
    function setBrightness(value) {
        requested = Math.max(1, Math.min(100, Math.round(value)))
        writeDelay.restart()
    }
    Timer {
        id: writeDelay
        interval: 65
        onTriggered: {
            if (backlight.running) restart()
            else backlight.exec(["light", "-S", String(state.requested)])
        }
    }
    Process {
        id: backlight
        onExited: {
            if (!writeDelay.running) state.send("refresh")
        }
    }
    Process {
        id: bridge
        command: ["python", "-u", Quickshell.shellPath(state.hyprland ? "desktop_hypr.py" : "desktop.py")]
        stdinEnabled: true
        running: true
        stdout: SplitParser {
            onRead: line => {
                const data = JSON.parse(line)
                if (data.wm) state.wm = data.wm
                if (data.stats) {
                    state.stats = data.stats
                    if (!backlight.running && !writeDelay.running) state.requested = -1
                }
                if (data.notifications) state.notifications = data.notifications
            }
        }
        onExited: Qt.exit(1)
    }
    Process {
        id: packages
        command: ["timeout", "60", "checkupdates", "--nocolor"]
        stdout: StdioCollector { id: packageList }
        onExited: code => {
            // checkupdates returns 2 when there are no pending packages.
            state.updateFailed = code !== 0 && code !== 2
            if (!state.updateFailed)
                state.updates = code === 2 ? [] : packageList.text.trim().split("\n").filter(Boolean)
        }
    }
    Timer {
        interval: 3600000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: state.refreshUpdates()
    }
}
