import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core.config
import "ui"
import "../../core/config/BarAppearance.js" as Appearance

PanelWindow {
    id: root
    signal launcherRequested(string output)
    signal settingsRequested()

    readonly property int dockSize: Config.appearance.get("bar.dockSize", 42)
    readonly property var barSettings: Config.appearance.get("bar", {})
    readonly property bool topEdge: barSettings.dockSide === "top"
    readonly property string alignment: barSettings.dockAlignment ?? "center"
    readonly property int edgeInset: Appearance.dockInset(barSettings)

    readonly property var primaryOutput: Quickshell.screens.find(output =>
        output.name === Config.appearance.get("monitors.primary", "")) ?? Quickshell.screens[0]
    screen: primaryOutput ?? null
    visible: !!primaryOutput && !Config.appearance.get("bar.hiddenMonitors", []).includes(primaryOutput.name)
    anchors {
        top: root.topEdge
        bottom: !root.topEdge
        left: root.alignment === "left"
        right: root.alignment === "right"
    }
    margins {
        top: root.topEdge ? root.edgeInset : 0
        bottom: root.topEdge ? 0 : root.edgeInset
        left: root.alignment === "left" ? 6 : 0
        right: root.alignment === "right" ? 6 : 0
    }
    implicitWidth: Math.max(1, Math.min((primaryOutput?.width ?? 800) - 12,
        dock.implicitWidth))
    implicitHeight: dockSize
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    color: "transparent"

    DockContent {
        id: dock
        anchors.fill: parent
        dockSize: root.dockSize
        onLauncherRequested: root.launcherRequested(root.primaryOutput?.name ?? "")
        onSettingsRequested: root.settingsRequested()
    }
}
