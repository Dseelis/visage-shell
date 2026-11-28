import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.core.config
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    property bool available: false
    property string message: ""
    Component.onCompleted: backup.start(["backup", "list"])
    DesktopSettingsJob {
        id: backup
        script: ""
        onSucceeded: result => { root.available = result.available; root.message = ""; }
        onFailed: message => root.message = message
    }
    RowLayout {
        SettingButton {
            text: Language.text("Резервная копия")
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
    SettingText { text: root.message || (root.available ? Language.text("Резервная копия настроек сохранена") : "") }
    ReleaseSettings { Layout.fillWidth: true }
}
