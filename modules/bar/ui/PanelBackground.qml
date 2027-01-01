import QtQuick
import QtQuick.Shapes
import qs.core.theme

Item {
    id: root
    required property string style
    required property bool atBottom
    property color fillColor: Theme.surface
    property color highlightColor: fillColor
    required property real cornerRadius
    readonly property real curve: Math.max(0, Math.min(cornerRadius, height / 2, width / 6))

    Rectangle {
        anchors.fill: parent
        visible: root.style !== "flare"
        color: root.fillColor
        gradient: Gradient {
            GradientStop { position: 0; color: root.highlightColor }
            GradientStop { position: 1; color: root.fillColor }
        }
        radius: root.style === "flat" || root.style === "hug" ? 0 : root.curve
        topLeftRadius: root.style === "inner" && !root.atBottom ? 0 : radius
        topRightRadius: topLeftRadius
        bottomLeftRadius: root.style === "inner" && root.atBottom ? 0 : radius
        bottomRightRadius: bottomLeftRadius
        border.width: root.style === "float" ? Math.max(1, Theme.borderWidth) : 0
        border.color: Theme.border
    }

    Shape {
        anchors.fill: parent
        visible: root.style === "flare"
        transform: Scale { origin.y: root.height / 2; yScale: root.atBottom ? -1 : 1 }

        ShapePath {
            strokeWidth: -1
            fillColor: root.fillColor
            startX: 0
            startY: 0
            PathLine { x: root.width; y: 0 }
            PathQuad { controlX: root.width - root.curve; controlY: 0; x: root.width - root.curve; y: root.height / 2 }
            PathQuad { controlX: root.width - root.curve; controlY: root.height; x: root.width - 2 * root.curve; y: root.height }
            PathLine { x: 2 * root.curve; y: root.height }
            PathQuad { controlX: root.curve; controlY: root.height; x: root.curve; y: root.height / 2 }
            PathQuad { controlX: root.curve; controlY: 0; x: 0; y: 0 }
        }
    }
}
