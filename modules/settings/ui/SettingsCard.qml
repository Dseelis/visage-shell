import QtQuick
import qs.core.theme

Rectangle {
    radius: Math.round(20 * Theme.radiusScale)
    gradient: Gradient {
        GradientStop { position: 0; color: Theme.surfaceVariant }
        GradientStop { position: 1; color: Theme.tintedSurface(Theme.surfaceVariant, Theme.isDark ? 0.045 : 0.025) }
    }
    border.width: Theme.borderWidth
    border.color: Theme.borderSubtle
}
