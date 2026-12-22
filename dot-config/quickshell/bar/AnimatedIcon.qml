import QtQuick
import QtQuick.Effects

Item {
    id: root
    property url source: ""
    property real level: 0
    property color color: Theme.text
    property int size: 18
    implicitWidth: size
    implicitHeight: size

    readonly property real load: Math.max(0, Math.min(1, level))
    property real needleAngle: -120 + 240 * load
    property real spinAngle: 0
    Behavior on needleAngle {
        NumberAnimation { duration: 550; easing.type: Easing.OutCubic }
    }

    Timer {
        interval: 16
        repeat: true
        running: root.visible
        onTriggered: root.spinAngle = (root.spinAngle + 0.5 + 8.5 * root.load) % 360
    }

    Image {
        id: track
        anchors.fill: parent
        source: root.source
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
        fillMode: Image.PreserveAspectFit
        smooth: true
        rotation: root.spinAngle
        transformOrigin: Item.Center
        layer.enabled: true
        layer.effect: MultiEffect {
            colorization: 1.0
            colorizationColor: root.color
        }
    }

    Image {
        id: needle
        anchors.fill: parent
        source: Qt.resolvedUrl("icons/cpu-needle.svg")
        sourceSize.width: root.size * 2
        sourceSize.height: root.size * 2
        fillMode: Image.PreserveAspectFit
        smooth: true
        rotation: root.needleAngle
        transformOrigin: Item.Center
        layer.enabled: true
        layer.effect: MultiEffect {
            colorization: 1.0
            colorizationColor: root.color
        }
    }
}
