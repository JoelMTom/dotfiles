import QtQuick

Item {
    id: root
    property string label: ""
    property string display: ""
    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 1
    property color tint: Theme.blue
    readonly property real ratio: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0
    signal moved(real value)

    implicitHeight: 52
    height: 52

    Text {
        id: caption
        anchors.left: parent.left
        anchors.leftMargin: 2
        anchors.top: parent.top
        text: root.label
        font.family: Theme.font
        font.pixelSize: 14
        color: Theme.text
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: caption.verticalCenter
        text: root.display
        font.family: Theme.font
        font.pixelSize: 13
        color: Theme.muted
    }
    Rectangle {
        id: track
        x: 8
        y: 34
        width: parent.width - 16
        height: 6
        radius: 3
        color: Theme.surface
        border.color: Theme.line
        border.width: 1
    }
    Rectangle {
        x: track.x
        y: track.y
        width: Math.max(6, track.width * root.ratio)
        height: track.height
        radius: 3
        color: root.tint
    }
    Rectangle {
        id: handle
        x: track.x + track.width * root.ratio - width / 2
        y: track.y + (track.height - height) / 2
        width: 14
        height: 14
        radius: 7
        color: root.tint
        border.color: Theme.base
        border.width: 2
        scale: drag.pressed || drag.containsMouse ? 1.18 : 1
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        id: drag
        x: 0
        y: 22
        width: parent.width
        height: 30
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function update(px) {
            const n = Math.max(0, Math.min(1, (px - track.x) / track.width))
            const raw = root.from + n * (root.to - root.from)
            const stepped = Math.round((raw - root.from) / root.step) * root.step + root.from
            const next = Math.max(root.from, Math.min(root.to, stepped))
            root.moved(next)
        }
        onPressed: event => update(event.x)
        onPositionChanged: event => {
            if (pressed) update(event.x)
        }
    }
}
