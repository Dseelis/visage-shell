import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property bool available: false
    property string message: ""
    Component.onCompleted: backup.start(["backup", "list"])

    DesktopSettingsJob {
        id: backup
        script: ""
        onSucceeded: result => { root.available = result.available; root.message = ""; }
        onFailed: message => root.message = message
    }

    // Card: Backup & restore
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: backupCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: backupCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Резервная копия")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                SettingButton {
                    text: Language.text("Резервная копия")
                    filled: true
                    enabled: !backup.running
                    onClicked: backup.start(["backup", "save"])
                }

                SettingButton {
                    text: Language.text("Восстановить настройки")
                    enabled: root.available && !backup.running
                    onClicked: confirm.open()

                    Menu {
                        id: confirm
                        MenuItem {
                            text: Language.text("Подтвердить")
                            onTriggered: backup.start(["backup", "restore"])
                        }
                    }
                }
            }

            SettingText {
                visible: !!text
                text: root.message || (root.available ? Language.text("Резервная копия настроек сохранена") : "")
                font.pixelSize: Theme.fontSize.xs
            }
        }
    }

    ReleaseSettings { Layout.fillWidth: true }
}
