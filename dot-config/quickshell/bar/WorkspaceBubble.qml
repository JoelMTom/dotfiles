import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property int index: 0
    property real tagWidth: 36
    property real spacing: 3
    property real baseHeight: 30
    property color tint: Theme.blue

    readonly property real targetCenter: index * (tagWidth + spacing) + tagWidth / 2
    property real startCenter: targetCenter
    property real endCenter: targetCenter
    property real progress: 1

    function clamp01(value) {
        return Math.max(0, Math.min(1, value))
    }
    function easeInOut(value) {
        const t = clamp01(value)
        return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2
    }
    function easeOutBack(value) {
        const t = clamp01(value)
        const c1 = 1.70158
        const c3 = c1 + 1
        return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2)
    }

    readonly property real shrinkP: clamp01(progress / 0.28)
    readonly property real travelP: clamp01((progress - 0.28) / 0.44)
    readonly property real growP: clamp01((progress - 0.72) / 0.28)
    readonly property real renderedCenter: startCenter + (endCenter - startCenter) * easeInOut(travelP)
    readonly property real smallScale: 0.32
    readonly property real bubbleScale: progress <= 0.28
        ? 1 - (1 - smallScale) * easeInOut(shrinkP)
        : progress <= 0.72
            ? smallScale
            : smallScale + (1 - smallScale) * easeOutBack(growP)
    readonly property real travelBulge: Math.sin(Math.PI * travelP)
    readonly property real bubbleWidth: baseHeight * bubbleScale * (1 + 1.8 * travelBulge)
    readonly property real bubbleHeight: baseHeight * bubbleScale * (1 - 0.25 * travelBulge)

    Component.onCompleted: {
        startCenter = targetCenter
        endCenter = targetCenter
        progress = 1
    }

    onTargetCenterChanged: {
        if (Math.abs(targetCenter - endCenter) < 0.1) return
        startCenter = renderedCenter
        endCenter = targetCenter
        progress = 0
        morphAnimation.restart()
    }

    NumberAnimation {
        id: morphAnimation
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: 380
        easing.type: Easing.Linear
    }

    Item {
        id: blob
        x: root.renderedCenter - width / 2
        y: (root.height - height) / 2
        width: root.bubbleWidth
        height: root.bubbleHeight

        readonly property real rx: width / 2
        readonly property real ry: height / 2
        readonly property real cx: width / 2
        readonly property real cy: height / 2
        readonly property real kx: rx * 0.5523
        readonly property real ky: ry * 0.5523

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: root.tint
                strokeWidth: 0
                startX: blob.cx - blob.rx
                startY: blob.cy
                PathCubic {
                    control1X: blob.cx - blob.rx; control1Y: blob.cy - blob.ky
                    control2X: blob.cx - blob.kx; control2Y: blob.cy - blob.ry
                    x: blob.cx; y: blob.cy - blob.ry
                }
                PathCubic {
                    control1X: blob.cx + blob.kx; control1Y: blob.cy - blob.ry
                    control2X: blob.cx + blob.rx; control2Y: blob.cy - blob.ky
                    x: blob.cx + blob.rx; y: blob.cy
                }
                PathCubic {
                    control1X: blob.cx + blob.rx; control1Y: blob.cy + blob.ky
                    control2X: blob.cx + blob.kx; control2Y: blob.cy + blob.ry
                    x: blob.cx; y: blob.cy + blob.ry
                }
                PathCubic {
                    control1X: blob.cx - blob.kx; control1Y: blob.cy + blob.ry
                    control2X: blob.cx - blob.rx; control2Y: blob.cy + blob.ky
                    x: blob.cx - blob.rx; y: blob.cy
                }
            }
        }
    }
}
