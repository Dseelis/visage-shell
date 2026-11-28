pragma Singleton
import QtQuick
import qs.core.theme as Visage

QtObject {
    readonly property color accent: Visage.Theme.primary
    readonly property color surface: Visage.Theme.surface
    readonly property color onSurface: Visage.Theme.textPrimary
    readonly property color onSurfaceVariant: Visage.Theme.textSecondary
    readonly property real wallLstar: overLstar(0, Visage.Theme.wallpaperAccent)
    function overLstar(l, color) {
        const y = Visage.Theme.luminance(color);
        return (y > 0.008856 ? 116 * Math.cbrt(y) - 16 : 903.3 * y) * color.a + l * (1 - color.a);
    }
    function lstarAt(x, y, w, h) { return wallLstar; }
    function calmSpot(w, h, margin) { return Qt.point(Math.max(margin, (1 - w) / 2), Math.max(margin, (1 - h) / 2)); }
    function inkOn(l) { return l > 56 ? "#15100b" : "#f5e6d6"; }
    function inkDimOn(l) { return l > 56 ? "#41362c" : "#dbc5b3"; }
    function inkSoftOn(l) { return l > 56 ? "#30271f" : "#ead7c7"; }
    function accentOn(l) { return l > 56 ? Visage.Theme.accent : accent; }
}
