pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property string icons: "JetBrainsMono Nerd Font Propo"
    readonly property string configHome: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME")
        return xdg && String(xdg).length > 0
            ? String(xdg)
            : String(Quickshell.env("HOME") || "") + "/.config"
    }
    readonly property string statePath: configHome + "/quickshell-theme"
    readonly property var themeIds: ["tokyonight", "oxocarbon", "nightfox", "carbonfox"]
    readonly property var themeNames: ({
        tokyonight: "Tokyo Night",
        oxocarbon: "Oxocarbon",
        nightfox: "Nightfox",
        carbonfox: "Carbonfox"
    })
    readonly property var palettes: ({
        tokyonight: {
            base: "#1a1b26", surface: "#24283b", hover: "#343b58", line: "#414868",
            text: "#c0caf5", muted: "#929bc4", blue: "#7aa2f7", cyan: "#7dcfff",
            green: "#9ece6a", gold: "#e0af68", purple: "#bb9af7", red: "#f7768e"
        },
        oxocarbon: {
            base: "#161616", surface: "#262626", hover: "#393939", line: "#525252",
            text: "#f2f4f8", muted: "#9a9a9a", blue: "#78a9ff", cyan: "#3ddbd9",
            green: "#42be65", gold: "#ff7eb6", purple: "#be95ff", red: "#ee5396"
        },
        nightfox: {
            base: "#192330", surface: "#212e3f", hover: "#29394f", line: "#39506d",
            text: "#cdcecf", muted: "#738091", blue: "#719cd6", cyan: "#63cdcf",
            green: "#81b29a", gold: "#dbc074", purple: "#9d79d6", red: "#c94f6d"
        },
        carbonfox: {
            base: "#161616", surface: "#252525", hover: "#353535", line: "#535353",
            text: "#f2f4f8", muted: "#7b7c7e", blue: "#78a9ff", cyan: "#33b1ff",
            green: "#25be6a", gold: "#08bdba", purple: "#be95ff", red: "#ee5396"
        }
    })
    property string current: "tokyonight"
    readonly property var p: palettes[current] || palettes.tokyonight
    readonly property color base: p.base
    readonly property color surface: p.surface
    readonly property color hover: p.hover
    readonly property color line: p.line
    readonly property color text: p.text
    readonly property color muted: p.muted
    readonly property color blue: p.blue
    readonly property color cyan: p.cyan
    readonly property color green: p.green
    readonly property color gold: p.gold
    readonly property color purple: p.purple
    readonly property color red: p.red

    FileView {
        id: stateFile
        path: theme.statePath
        blockLoading: true
        watchChanges: true
        atomicWrites: true
        printErrors: false
        onLoaded: theme.syncFromFile()
        onTextChanged: theme.syncFromFile()
        onFileChanged: stateFile.reload()
    }
    Component.onCompleted: {
        syncFromFile()
        if (stateFile.text().trim() === "")
            stateFile.setText(current + "\n")
    }
    function syncFromFile() {
        const value = stateFile.text().trim()
        if (palettes[value]) current = value
    }
    function setTheme(id) {
        if (!palettes[id]) return
        current = id
        Quickshell.execDetached([configHome + "/quickshell/theme-switch", id])
    }
}
