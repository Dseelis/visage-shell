import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.core.compositor
import qs.core.config
import qs.core.theme

Flickable {
    id: root

    required property var workspaces
    signal workspaceSelected()
    implicitHeight: 76
    contentWidth: Math.max(width, tiles.implicitWidth)
    contentHeight: height
    flickableDirection: Flickable.HorizontalFlick
    clip: true
    Accessible.name: Language.text("Рабочие столы")

    RowLayout {
        id: tiles
        width: root.contentWidth
        height: root.height
        spacing: Theme.spacing.sm

        Repeater {
            model: root.workspaces

            Button {
                id: tile
                required property var modelData
                readonly property var activeWindow: Compositor.windows.find(window => window.id === modelData.active_window_id)
                readonly property bool active: !!modelData.is_active

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 78
                Layout.preferredWidth: 88
                hoverEnabled: true
                padding: 8
                text: modelData.name?.startsWith("visage-") ? modelData.name.slice(7)
                    : modelData.name || String(modelData.idx)
                Accessible.name: Language.text("Рабочие столы") + " · " + text

                onClicked: {
                    Compositor.focusWorkspace(modelData);
                    root.workspaceSelected();
                }

                background: Rectangle {
                    radius: Theme.radius.md
                    color: tile.active ? Theme.accentContainer : tile.hovered ? Theme.surfaceElevated : Theme.surfaceVariant
                    border.width: tile.visualFocus || tile.active ? Math.max(1, Theme.borderWidth) : Theme.borderWidth
                    border.color: tile.visualFocus || tile.active ? Theme.primary : Theme.borderSubtle
                }

                contentItem: ColumnLayout {
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: tile.text
                        textFormat: Text.PlainText
                        color: tile.active ? Theme.onAccentContainer : Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.lg
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: !!text
                        text: tile.activeWindow?.title || tile.activeWindow?.app_id || ""
                        textFormat: Text.PlainText
                        color: tile.active ? Theme.onAccentContainer : Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.xs
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
