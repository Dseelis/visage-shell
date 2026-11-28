import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme
import "../settings/ui"

OverlayWindow {
    id: root

    Component.onCompleted: Qt.callLater(history.focusSearch)

    Rectangle {
        width: Math.min(620, root.width > 32 ? root.width - 32 : 620)
        height: Math.min(530, root.height > 32 ? root.height - 32 : 530)
        color: Theme.surface
        radius: Theme.radius.xl
        border.color: Theme.border
        border.width: Theme.borderWidth

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: Theme.spacing.lg

            RowLayout {
                Layout.fillWidth: true
                ShellIcon { name: "clipboard"; color: Theme.primary }
                SettingText {
                    text: Language.text("Буфер обмена")
                    color: Theme.textPrimary
                    font.pixelSize: Theme.fontSize.xxl
                }
                SettingButton {
                    symbol: "close"
                    Accessible.name: Language.text("Закрыть")
                    onClicked: root.closeRequested()
                }
            }

            Flickable {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: history.implicitHeight
                clip: true
                ScrollBar.vertical: ScrollBar {}

                ClipboardHistory {
                    id: history
                    width: Math.max(0, list.width - 8)
                    onCopied: root.closeRequested()
                }
            }
        }
    }
}
