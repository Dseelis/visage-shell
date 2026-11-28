pragma Singleton
import QtQuick

QtObject {
    readonly property color brand: "#e2342a"
    readonly property color accent: Scheme.accent
    readonly property color surface: Scheme.surface
    readonly property color cardBot: Scheme.surface
    readonly property color ink: Scheme.onSurface
    readonly property color inkDim: Scheme.onSurfaceVariant
    readonly property color faint: Qt.rgba(ink.r, ink.g, ink.b, 0.42)
    readonly property color line: Qt.rgba(ink.r, ink.g, ink.b, 0.16)
    readonly property color lineStrong: faint
    readonly property color hair: Qt.rgba(ink.r, ink.g, ink.b, 0.13)
    readonly property color tile: Qt.rgba(ink.r, ink.g, ink.b, 0.06)
    readonly property color tileHover: Qt.rgba(ink.r, ink.g, ink.b, 0.10)
    readonly property color shadow: "#8c000000"
    readonly property int radius: 0
    readonly property int radiusWidget: 14
    readonly property int radiusTile: 9
    readonly property int quick: 140
    readonly property int medium: 260
    readonly property int ease: Easing.OutExpo
    readonly property string display: "Fraunces"
    readonly property string font: "Space Grotesk"
    readonly property string mono: "JetBrainsMono Nerd Font"
    function inkOn(l) { return Scheme.inkOn(l); }
    function inkOn2(l, c) { return c || Scheme.inkOn(l); }
    function inkDimOn2(l, c) { return c ? Qt.alpha(c, 0.7) : Scheme.inkDimOn(l); }
    function inkSoftOn2(l, c) { return c ? Qt.alpha(c, 0.85) : Scheme.inkSoftOn(l); }
    function accentOn2(l, c) { return c || Scheme.accentOn(l); }
}
