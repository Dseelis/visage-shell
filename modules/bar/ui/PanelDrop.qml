import QtQuick
import QtQuick.Shapes
import qs.core.theme

Shape {
    id: root

    property color fillColor: Theme.surface
    required property bool atBottom
    required property bool flushLeft
    required property bool flushRight
    readonly property real curve: Math.min(15, width / 4, height / 2)
    readonly property real leftCurve: flushLeft ? 0 : curve
    readonly property real rightCurve: flushRight ? 0 : curve
    readonly property real lip: Math.max(0, height - 1)

    preferredRendererType: Shape.CurveRenderer
    transform: Scale {
        origin.y: root.height / 2
        yScale: root.atBottom ? -1 : 1
    }

    ShapePath {
        fillColor: root.fillColor
        strokeColor: Theme.border
        strokeWidth: Theme.borderWidth ? Theme.borderWidth : -1
        startX: 0
        startY: -1
        PathLine { x: root.width; y: -1 }
        PathCubic {
            control1X: root.width - root.rightCurve
            control1Y: 2
            control2X: root.width
            control2Y: root.lip
            x: root.width - 2 * root.rightCurve
            y: root.lip
        }
        PathLine { x: 2 * root.leftCurve; y: root.lip }
        PathCubic {
            control1X: 0
            control1Y: root.lip
            control2X: root.leftCurve
            control2Y: 2
            x: 0
            y: -1
        }
    }
}
