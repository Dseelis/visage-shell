import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.core.config
import qs.core.theme

ShellSurface {
    id: root

    property int dockSize: Config.appearance.get("bar.dockSize", 42)
    property bool interactive: true
    readonly property int iconSize: Math.max(22, dockSize - 10)
    readonly property var apps: {
        const pinned = Config.appearance.get("launcher.pinned", []);
        const ids = pinned.length ? pinned : [
            Config.appearance.get("defaults.fileManager", ""),
            Config.appearance.get("defaults.browser", ""),
            Config.appearance.get("defaults.terminal", "")
        ];
        return [...new Set(ids)].map(id => id && DesktopEntries.byId(id)).filter(app => !!app);
    }

    signal launcherRequested()
    signal settingsRequested()

    implicitWidth: launcherButton.implicitWidth + settingsButton.implicitWidth
        + dockItems.implicitWidth + (apps.length ? 18 : 13)
    implicitHeight: dockSize
    radius: Math.min(height / 2, Theme.radius.lg)

    RowLayout {
        anchors.fill: parent
        anchors.margins: 4

        DockAction {
            id: launcherButton
            preview: !root.interactive
            symbol: "applications"
            implicitHeight: root.iconSize
            implicitWidth: root.iconSize
            cornerRadius: 6
            Accessible.name: Language.text("Приложения")
            onClicked: if (root.interactive) root.launcherRequested()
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
                        y: Math.max(0, (dockItems.height - height) / 2)
                        padding: 5
                        text: modelData.name
                        hoverEnabled: true
                        onClicked: if (root.interactive) modelData.execute()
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

        DockAction {
            id: settingsButton
            preview: !root.interactive
            symbol: "settings"
            implicitHeight: root.iconSize
            implicitWidth: root.iconSize
            cornerRadius: 6
            Accessible.name: Language.text("Настройки")
            onClicked: if (root.interactive) root.settingsRequested()
        }
    }
}
