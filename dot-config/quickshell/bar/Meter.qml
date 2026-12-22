import QtQuick

Column {
    id: meter
    required property string title
    required property string detail
    required property color tint
    required property real value
    property bool interactive: false
    signal adjusted(real percent)
    spacing: 3
    Item {
        width: parent.width
        height: 19
        Label { text: meter.title }
        Label { text: meter.detail; color: meter.tint; anchors.right: parent.right }
    }
    Item {
        width: parent.width
        height: meter.interactive ? 22 : 12
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: meter.interactive ? 8 : 6
            radius: height / 2
            color: Theme.hover
            Rectangle {
                width: parent.width * Math.min(1, Math.max(0, meter.value))
                height: parent.height
                radius: parent.radius
                color: meter.tint
                Behavior on width { NumberAnimation { duration: 95 } }
                Rectangle {
                    visible: meter.interactive
                    anchors.verticalCenter: parent.verticalCenter
                    x: parent.width - 7
                    width: 14
                    height: 14
                    radius: 7
                    color: Theme.text
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: meter.interactive
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => meter.adjusted(mouse.x * 100 / width)
            onPositionChanged: mouse => { if (pressed) meter.adjusted(mouse.x * 100 / width) }
            onWheel: wheel => meter.adjusted(meter.value * 100 + 5 * Math.sign(wheel.angleDelta.y))
        }
    }
}
