import QtQuick

Item {
    id: row
    required property string label
    required property string detail
    required property color tint
    required property real value
    property real uiScale: 1.0
    width: parent ? parent.width : 240
    height: Math.round(40 * uiScale)

    Text {
        x: 0
        y: 0
        width: parent.width * 0.48
        text: row.label
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Math.max(9, Math.round(12 * row.uiScale))
        font.letterSpacing: 1.2 * row.uiScale
        color: Theme.muted
    }
    Text {
        anchors.right: parent.right
        y: -2
        width: parent.width * 0.50
        horizontalAlignment: Text.AlignRight
        text: row.detail
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Math.max(10, Math.round(14 * row.uiScale))
        color: Theme.text
    }
    Rectangle {
        x: 0
        y: Math.round(24 * row.uiScale)
        width: parent.width
        height: Math.max(3, Math.round(5 * row.uiScale))
        radius: height / 2
        color: Theme.hover
        Rectangle {
            width: parent.width * Math.min(1, Math.max(0, row.value))
            height: parent.height
            radius: parent.radius
            color: row.tint
            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        }
    }
}
