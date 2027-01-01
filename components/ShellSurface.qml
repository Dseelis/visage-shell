import QtQuick
import qs.core.theme

Rectangle {
    id: root

    readonly property real fillAlpha: Math.min(Theme.surfaceOpacity, 0.95)

    radius: Math.round(28 * Theme.radiusScale)
    border.width: Theme.borderWidth
    border.color: Theme.borderSubtle

    gradient: Gradient {
        GradientStop {
            position: 0
            color: Qt.rgba(Theme.surfaceVariant.r, Theme.surfaceVariant.g, Theme.surfaceVariant.b,
                root.fillAlpha)
        }
        GradientStop {
            position: 1
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, root.fillAlpha)
        }
    }
}
