import QtQuick

Rectangle {
    id: chip
    property string icon: ""
    property url iconSource: ""
    property real iconLevel: 0
    property string label: ""
    property color tint: Theme.blue
    property color background: "transparent"
    property int iconSize: 18
    property int labelSize: 15
    property int padding: 9
    property int maxLabelWidth: 1000
    property bool selected: false
    readonly property bool hovered: hit.containsMouse
    signal clicked(var event)
    signal scrolled(int direction)

    implicitHeight: 26
    implicitWidth: content.implicitWidth + 2 * padding
    radius: 8
    opacity: enabled ? 1 : 0.45
    color: selected ? tint : hovered ? Theme.hover : background
    Behavior on color { ColorAnimation { duration: 125 } }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7
        AnimatedIcon {
            visible: chip.iconSource.toString() !== ""
            source: chip.iconSource
            level: chip.iconLevel
            color: chip.selected ? Theme.base : chip.tint
            size: chip.iconSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            visible: chip.icon !== ""
            text: chip.icon
            width: chip.iconSize
            height: chip.height
            horizontalAlignment: Text.AlignHCenter
            font.family: Theme.icons
            font.pixelSize: chip.iconSize
            color: chip.selected ? Theme.base : chip.tint
        }
        Label {
            visible: chip.label !== ""
            text: chip.label
            width: Math.min(implicitWidth, chip.maxLabelWidth)
            font.pixelSize: chip.labelSize
            color: chip.selected ? Theme.base : Theme.text
            height: chip.height
        }
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => chip.clicked(event)
        onWheel: event => {
            if (event.angleDelta.y) chip.scrolled(Math.sign(event.angleDelta.y))
        }
    }
}
