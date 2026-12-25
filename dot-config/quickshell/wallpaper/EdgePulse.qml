import QtQuick

Item {
    id: root
    anchors.fill: parent

    property color color: Theme.cyan
    property real pulse: 0.5

    readonly property real s: Math.max(0.7, Math.min(width / 1920, height / 1080))
    readonly property real band: Math.round(18 * s)
    readonly property real line: Math.max(1, Math.round(2 * s))
    readonly property real alpha: Math.max(0, Math.min(1, pulse))

    // Top
    Rectangle {
        x: 0
        y: 0
        width: parent.width
        height: root.band
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.38 * root.alpha) }
            GradientStop { position: 1.0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.0) }
        }
    }
    Rectangle {
        x: 0; y: 0; width: parent.width; height: root.line
        color: root.color
        opacity: 0.72 * root.alpha
    }

    // Bottom
    Rectangle {
        x: 0
        y: parent.height - height
        width: parent.width
        height: root.band
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.38 * root.alpha) }
        }
    }
    Rectangle {
        x: 0
        y: parent.height - height
        width: parent.width
        height: root.line
        color: root.color
        opacity: 0.72 * root.alpha
    }

    // Left
    Rectangle {
        x: 0; y: 0; width: root.band; height: parent.height
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.38 * root.alpha) }
            GradientStop { position: 1.0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.0) }
        }
    }
    Rectangle {
        x: 0; y: 0; width: root.line; height: parent.height
        color: root.color
        opacity: 0.72 * root.alpha
    }

    // Right
    Rectangle {
        x: parent.width - width; y: 0; width: root.band; height: parent.height
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(root.color.r, root.color.g, root.color.b, 0.38 * root.alpha) }
        }
    }
    Rectangle {
        x: parent.width - width; y: 0; width: root.line; height: parent.height
        color: root.color
        opacity: 0.72 * root.alpha
    }
}
