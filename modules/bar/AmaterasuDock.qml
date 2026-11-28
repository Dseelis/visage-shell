import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.core.config
import qs.core.theme

PanelWindow {
    id: root
    signal launcherRequested(string output)
    signal settingsRequested()

    readonly property int dockSize: Config.appearance.get("bar.dockSize", 42)
    readonly property int iconSize: Math.max(22, dockSize - 10)
    readonly property bool topEdge: Config.appearance.get("bar.dockSide", "bottom") === "top"
    readonly property string alignment: Config.appearance.get("bar.dockAlignment", "center")
    readonly property bool sharedEdge: (Config.appearance.get("bar.side", "top") === "top") === topEdge
    readonly property int edgeInset: 6 + (sharedEdge && !Config.appearance.get("bar.autoHide", false)
        ? Config.appearance.get("bar.height", 40) + Config.appearance.get("bar.margin", 0) : 0)

    readonly property var primaryOutput: Quickshell.screens.find(output =>
        output.name === Config.appearance.get("monitors.primary", "")) ?? Quickshell.screens[0]
    readonly property var apps: {
        const pinned = Config.appearance.get("launcher.pinned", []);
        const ids = pinned.length ? pinned : [
            Config.appearance.get("defaults.fileManager", ""),
            Config.appearance.get("defaults.browser", ""),
            Config.appearance.get("defaults.terminal", "")
        ];
        return [...new Set(ids)].map(id => id && DesktopEntries.byId(id)).filter(app => !!app);
    }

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
        launcherButton.implicitWidth + settingsButton.implicitWidth + dockItems.implicitWidth + (apps.length ? 18 : 13)))
    implicitHeight: dockSize
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Theme.surface
        border.width: Theme.borderWidth
        border.color: Theme.border

        RowLayout {
            anchors.fill: parent
            anchors.margins: 4

            TonalButton {
                id: launcherButton
                symbol: "applications"
                implicitHeight: root.iconSize
                implicitWidth: root.iconSize
                cornerRadius: 6
                Accessible.name: Language.text("Приложения")
                onClicked: root.launcherRequested(root.primaryOutput?.name ?? "")
            }

            Flickable {
                id: pins
                visible: root.apps.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitWidth: dockItems.implicitWidth
                contentWidth: dockItems.implicitWidth
                contentHeight: height
                flickableDirection: Flickable.HorizontalFlick
                clip: true

                Row {
                    id: dockItems
                    height: pins.height
                    spacing: 4

                    Repeater {
                        model: root.apps
                        Button {
                            id: shortcut
                            required property var modelData
                            width: root.iconSize
                            height: root.iconSize
                            padding: 5
                            text: modelData.name
                            hoverEnabled: true
                            onClicked: modelData.execute()
                            background: Rectangle {
                                radius: 5
                                color: shortcut.hovered || shortcut.visualFocus ? Theme.accentContainer : Theme.surfaceVariant
                            }
                            contentItem: Item {
                                IconImage {
                                    id: icon
                                    anchors.fill: parent
                                    source: shortcut.modelData.icon?.startsWith("/") ? "file://" + shortcut.modelData.icon
                                        : Quickshell.iconPath(shortcut.modelData.icon || "application-x-executable", true)
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: icon.status !== Image.Ready
                                    text: shortcut.text.charAt(0).toUpperCase()
                                    color: Theme.textPrimary
                                }
                            }
                        }
                    }
                }
            }

            TonalButton {
                id: settingsButton
                symbol: "settings"
                implicitHeight: root.iconSize
                implicitWidth: root.iconSize
                cornerRadius: 6
                Accessible.name: Language.text("Настройки")
                onClicked: root.settingsRequested()
            }
        }
    }
}
