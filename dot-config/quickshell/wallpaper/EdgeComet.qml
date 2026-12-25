import QtQuick

Item {
    id: root
    anchors.fill: parent

    property real phase: 0
    property real speed: 0.16
    property real offset: 0
    property color color: Theme.cyan

    readonly property real s: Math.max(0.7, Math.min(width / 1920, height / 1080))
    readonly property real band: Math.max(3, Math.round(8 * s))
    readonly property real p: {
        const value = (phase * speed + offset) % 1
        return value < 0 ? value + 1 : value
    }
    readonly property real per: Math.max(1, 2 * (width + height))
    readonly property real topLen: width / per
    readonly property real rightLen: height / per
    readonly property real bottomLen: width / per
    readonly property real leftLen: height / per
    readonly property bool onTop: p < topLen
    readonly property bool onRight: p >= topLen && p < topLen + rightLen
    readonly property bool onBottom: p >= topLen + rightLen && p < topLen + rightLen + bottomLen
    readonly property bool onLeft: p >= topLen + rightLen + bottomLen
    readonly property real topT: onTop ? p / Math.max(topLen, 0.0001) : 0
    readonly property real rightT: onRight ? (p - topLen) / Math.max(rightLen, 0.0001) : 0
    readonly property real bottomT: onBottom
        ? 1 - (p - topLen - rightLen) / Math.max(bottomLen, 0.0001) : 0
    readonly property real leftT: onLeft
        ? 1 - (p - topLen - rightLen - bottomLen) / Math.max(leftLen, 0.0001) : 0

    function mid(t) { return Math.max(0.01, Math.min(0.99, t)) }
    function start(t) { return Math.max(0.0, mid(t) - 0.18) }
    function end(t) { return Math.min(1.0, mid(t) + 0.18) }

    Rectangle {
        visible: root.onTop
        x: 0; y: 0
        width: root.width
        height: root.band
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: root.start(root.topT); color: "transparent" }
            GradientStop { position: root.mid(root.topT); color: root.color }
            GradientStop { position: root.end(root.topT); color: "transparent" }
        }
    }

    Rectangle {
        visible: root.onRight
        x: root.width - root.band; y: 0
        width: root.band
        height: root.height
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: root.start(root.rightT); color: "transparent" }
            GradientStop { position: root.mid(root.rightT); color: root.color }
            GradientStop { position: root.end(root.rightT); color: "transparent" }
        }
    }

    Rectangle {
        visible: root.onBottom
        x: 0; y: root.height - root.band
        width: root.width
        height: root.band
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: root.start(root.bottomT); color: "transparent" }
            GradientStop { position: root.mid(root.bottomT); color: root.color }
            GradientStop { position: root.end(root.bottomT); color: "transparent" }
        }
    }

    Rectangle {
        visible: root.onLeft
        x: 0; y: 0
        width: root.band
        height: root.height
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: root.start(root.leftT); color: "transparent" }
            GradientStop { position: root.mid(root.leftT); color: root.color }
            GradientStop { position: root.end(root.leftT); color: "transparent" }
        }
    }
}
