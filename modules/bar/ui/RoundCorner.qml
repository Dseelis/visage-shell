import QtQuick
import QtQuick.Shapes

Item {
    id: root

    enum Corner { TopLeft, TopRight, BottomLeft, BottomRight }
    property int corner: RoundCorner.Corner.TopLeft
    property int implicitSize: 20
    property color color: "#000000"

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    readonly property bool isTop: corner === RoundCorner.Corner.TopLeft || corner === RoundCorner.Corner.TopRight
    readonly property bool isLeft: corner === RoundCorner.Corner.TopLeft || corner === RoundCorner.Corner.BottomLeft

    Shape {
        anchors {
            top: root.isTop ? parent.top : undefined
            bottom: !root.isTop ? parent.bottom : undefined
            left: root.isLeft ? parent.left : undefined
            right: !root.isLeft ? parent.right : undefined
        }
        width: root.implicitSize
        height: root.implicitSize
        layer.enabled: true
        layer.smooth: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: path
            strokeWidth: -1
            fillColor: root.color
            pathHints: ShapePath.PathSolid | ShapePath.PathNonIntersecting

            startX: root.isLeft ? 0 : root.implicitSize
            startY: root.isTop ? 0 : root.implicitSize

            PathAngleArc {
                moveToStart: false
                centerX: root.implicitSize - path.startX
                centerY: root.implicitSize - path.startY
                radiusX: root.implicitSize
                radiusY: root.implicitSize
                startAngle: switch (root.corner) {
                    case RoundCorner.Corner.TopLeft: return 180;
                    case RoundCorner.Corner.TopRight: return -90;
                    case RoundCorner.Corner.BottomLeft: return 90;
                    case RoundCorner.Corner.BottomRight: return 0;
                }
                sweepAngle: 90
            }
            PathLine {
                x: path.startX
                y: path.startY
            }
        }
    }
}
