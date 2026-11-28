import QtQuick
import QtQuick.Shapes
import qs.core.theme

Item {
    id: root
    required property date now
    implicitWidth: 108
    implicitHeight: 108
    Accessible.role: Accessible.Clock
    Accessible.name: Qt.formatTime(now, "HH:mm")

    // Scale a single scalloped dial. Only the two hands change each minute.
    Shape {
        anchors.centerIn: parent
        width: 100
        height: 100
        scale: Math.min(root.width, root.height) / 100
        ShapePath {
            strokeWidth: -1
            fillColor: Theme.primary
            PathPolyline {
                path: {
                    const points = [];
                    for (let i = 0; i <= 240; ++i) {
                        const a = 2 * Math.PI * i / 240;
                        const radius = 47 + 2.5 * Math.cos(12 * a);
                        points.push(Qt.point(50 + radius * Math.sin(a), 50 - radius * Math.cos(a)));
                    }
                    return points;
                }
            }
        }
    }

    Repeater {
        model: 2
        Rectangle {
            required property int index
            width: index ? 3 : 5
            height: Math.min(root.width, root.height) * (index ? 0.34 : 0.23)
            radius: width / 2
            x: (root.width - width) / 2
            y: root.height / 2 - height
            transformOrigin: Item.Bottom
            rotation: index ? root.now.getMinutes() * 6 : (root.now.getHours() % 12 + root.now.getMinutes() / 60) * 30
            color: Theme.onPrimary
        }
    }
    Rectangle {
        anchors.centerIn: parent
        width: 7
        height: 7
        radius: 4
        color: Theme.onPrimary
    }
}
