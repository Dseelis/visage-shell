pragma Singleton
import QtQuick
import Quickshell
import qs.core.config
import qs.core.events
import qs.core.utils

Singleton {
    id: root

    // ===== состояние (из appearance.json) =====
    readonly property bool visageStyle: true
    readonly property string barStyle: Config.appearance.get("bar.itemStyle", "pills")
    readonly property bool barItemPills: barStyle === "pills"
    readonly property string mode: Config.appearance.get("theme.mode", "dark")
    readonly property string accentMode: Config.appearance.get("theme.accentMode", "wallpaper")
    readonly property string motionLevel: Config.appearance.get("motion.level",
        Config.appearance.get("motion.reduced", false) ? "none" : "all")
    readonly property bool reducedMotion: motionLevel === "none" || motionFactor === 0
    readonly property bool fullMotion: motionLevel === "all" && motionFactor > 0
    readonly property bool isDark: mode === "auto"
        ? clock.date.getHours() < 7 || clock.date.getHours() >= 21
        : mode === "system" ? Qt.styleHints.colorScheme !== Qt.Light : mode !== "light"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ===== Акцент =====
    readonly property color defaultAccent: "#C57449"
    readonly property color manualAccent: _safeColor(Config.appearance.get("theme.accent", ""), defaultAccent)
    readonly property color wallpaperAccent: WallpaperAccent.colorHex || defaultAccent

    readonly property color accent: accentMode === "manual" ? manualAccent
                                  : accentMode === "wallpaper" ? wallpaperAccent
                                  : defaultAccent

    // ===== Material Design 3 тональные палитры =====
    readonly property var _dark: ({
        background: "#1D1210", surface: "#2B1915", surfaceVariant: "#3B211A",
        surfaceElevated: "#4B2A21", surfaceOverlay: "#800C0908", surfaceInverse: "#F1E1CC",
        textPrimary: "#F2E1CD", textSecondary: "#D0B7A9", textTertiary: "#B29486",
        textDisabled: "#806C66", textInverse: "#281819",
        border: "#59413B", borderSubtle: "#493436", borderStrong: "#846458",
        success: "#A7BC92", warning: "#EAC183", error: "#EDA09A", info: "#D8B3A4"
    })
    readonly property var _light: ({
        background: "#E8D6C2", surface: "#F7E9D7", surfaceVariant: "#EFE0CE",
        surfaceElevated: "#E4CBB9", surfaceOverlay: "#6B2F1718", surfaceInverse: "#2C1C1C",
        textPrimary: "#2B1A1B", textSecondary: "#573A39", textTertiary: "#715245",
        textDisabled: "#A38272", textInverse: "#FAEDDC",
        border: "#AE8774", borderSubtle: "#D1AF9C", borderStrong: "#9B705D",
        success: "#4A6239", warning: "#855010", error: "#992B2A", info: "#794C42"
    })
    readonly property var _p: isDark ? _dark : _light

    // ===== Surface =====
    function tintedSurface(base, opacity) {
        return Qt.tint(base, Qt.rgba(accent.r, accent.g, accent.b, opacity));
    }

    readonly property color background: tintedSurface(_p.background, isDark ? 0.08 : 0.045)
    readonly property real surfaceOpacity: Config.appearance.get("visual.opacity", 1)
    readonly property color _surface: tintedSurface(_p.surface, isDark ? 0.10 : 0.055)
    readonly property color surface: Qt.rgba(_surface.r, _surface.g, _surface.b, surfaceOpacity)
    readonly property color surfaceVariant: tintedSurface(_p.surfaceVariant, isDark ? 0.13 : 0.08)
    readonly property color surfaceElevated: tintedSurface(_p.surfaceElevated, isDark ? 0.15 : 0.09)
    readonly property color surfaceOverlay: _p.surfaceOverlay
    readonly property color surfaceInverse: _p.surfaceInverse

    // ===== Text =====
    readonly property color textPrimary: _p.textPrimary
    readonly property color textSecondary: _p.textSecondary
    readonly property color textTertiary: _p.textTertiary
    readonly property color textDisabled: _p.textDisabled
    readonly property color textInverse: _p.textInverse
    readonly property color textOnAccent: onAccent

    // ===== Accent =====
    // Keep the original seed for export and derive a legible role for filled controls.
    readonly property color primary: isDark ? Qt.tint(accent, "#80ffffff")
        : luminance(accent) > 0.18 ? Qt.tint(accent, "#69000000") : accent
    readonly property color primaryInk: readableOn(root.primary)
    readonly property alias onPrimary: root.primaryInk
    readonly property color accentHover: isDark ? Qt.lighter(accent, 1.12) : Qt.darker(accent, 1.08)
    readonly property color accentPressed: isDark ? Qt.darker(accent, 1.12) : Qt.darker(accent, 1.2)
    readonly property color accentContainer: tintedSurface(_surface, isDark ? 0.34 : 0.23)
    readonly property color accentContainerHover: tintedSurface(_surface, isDark ? 0.40 : 0.30)
    readonly property color accentInk: readableOn(root.accent)
    readonly property alias onAccent: root.accentInk
    readonly property color containerInk: contrastRatio(root.textPrimary, root.accentContainer) >= 4.5
        ? root.textPrimary : readableOn(root.accentContainer)
    readonly property alias onAccentContainer: root.containerInk

    readonly property color primaryContainer: accentContainer
    readonly property color onPrimaryContainer: onAccentContainer
    readonly property color secondary: textSecondary
    readonly property color tertiary: isDark ? _p.info : _p.warning
    readonly property color surfaceContainer: surfaceVariant
    readonly property color onSurface: textPrimary
    readonly property color outline: borderSubtle
    readonly property bool backdropBlur: Config.appearance.get("visual.blur", true)
    readonly property int displaySize: Math.round(48 * textScale)
    readonly property int heroRadius: Math.round(32 * radiusScale)

    // ===== Border =====
    readonly property color border: tintedSurface(_p.border, 0.16)
    readonly property color borderSubtle: _p.borderSubtle
    readonly property color borderStrong: _p.borderStrong
    readonly property color borderFocus: accent

    // ===== Status =====
    readonly property color success: _p.success
    readonly property color warning: _p.warning
    readonly property color error: _p.error
    readonly property color info: _p.info

    // ===== Interactive =====
    readonly property color interactive: Qt.rgba(textPrimary.r, textPrimary.g, textPrimary.b, 0.06)
    readonly property color interactiveHover: Qt.rgba(textPrimary.r, textPrimary.g, textPrimary.b, 0.10)
    readonly property color interactivePressed: Qt.rgba(textPrimary.r, textPrimary.g, textPrimary.b, 0.15)
    readonly property color interactiveDisabled: Qt.rgba(textPrimary.r, textPrimary.g, textPrimary.b, 0.03)
    readonly property color focusRing: primary
    readonly property color selection: accentContainer

    // ===== Typography =====
    readonly property string fontFamily: Config.appearance.get("typography.family", "Inter")
    readonly property string fontMono: Config.appearance.get("typography.mono", "JetBrains Mono")
    readonly property string headingFamily: "Cormorant"
    readonly property real textScale: Config.appearance.get("typography.scale", 1)
    readonly property var fontSize: ({ xs: 11 * textScale, sm: 12 * textScale, md: 13 * textScale,
        lg: 15 * textScale, xl: 18 * textScale, xxl: 24 * textScale })
    readonly property var fontWeight: ({ regular: Font.Normal, medium: Font.Medium, bold: Font.DemiBold })

    // ===== Layout (Material Design 3) =====
    readonly property var spacing: ({ xs: 4, sm: 8, md: 12, lg: 16, xl: 24 })
    readonly property real radiusScale: Config.appearance.get("visual.radius", 1)
    readonly property var radius: ({
        sm: Math.round(8 * radiusScale),
        md: Math.round(12 * radiusScale),
        lg: Math.round(16 * radiusScale),
        xl: Math.round(24 * radiusScale),
        full: 9999
    })
    readonly property int borderWidth: Config.appearance.get("visual.borderWidth", 1)

    // ===== Motion =====
    readonly property real motionFactor: Config.appearance.get("motion.factor", 1)
    readonly property real motionScale: reducedMotion ? 0 : motionFactor * (motionLevel === "half" ? 0.55 : 1)
    readonly property var duration: ({
        fast: Math.round(160 * motionScale),
        normal: Math.round(260 * motionScale),
        slow: Math.round(400 * motionScale),
        decorative: fullMotion ? Math.round(220 * motionScale) : 0
    })
    readonly property int easing: Easing.OutCubic
    readonly property var expressiveBezier: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0]

    // ===== Public API =====
    function setMode(m) {
        if (["light", "dark", "system", "auto"].indexOf(m) < 0) {
            Logger.warning("Theme", "invalid mode: " + m);
            return;
        }
        Config.appearance.set("theme.mode", m);
    }

    function setAccentMode(m) {
        if (["default", "manual", "wallpaper"].indexOf(m) < 0) {
            Logger.warning("Theme", "invalid accent mode: " + m);
            return;
        }
        Config.appearance.set("theme.accentMode", m);
    }

    function setAccent(hex) {
        Config.appearance.set("theme.accent", String(hex));
    }

    // ===== Утилиты контраста (WCAG) =====
    function _lin(v) { return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }
    function luminance(c: color): real {
        return 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);
    }
    function contrastRatio(a: color, b: color): real {
        const x = luminance(a) + 0.05, y = luminance(b) + 0.05;
        return Math.max(x, y) / Math.min(x, y);
    }
    function readableOn(backgroundColor: color): color {
        // At this relative luminance, white and black have equal contrast.
        return luminance(backgroundColor) < 0.179 ? "#ffffff" : "#000000";
    }

    function _safeColor(value, fallback) {
        return /^#[0-9a-fA-F]{6}$/.test(String(value)) ? String(value) : fallback;
    }

    onIsDarkChanged: Events.emit("theme.updated", { isDark: isDark, accent: accent })
    onAccentChanged: Events.emit("theme.updated", { isDark: isDark, accent: accent })
}
