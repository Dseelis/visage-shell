import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 8
    property var bindings: []
    property string error: ""
    Component.onCompleted: job.start(["shortcuts"])
    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => { root.bindings = result; root.error = ""; }
        onFailed: message => root.error = message
    }
    VisageTextField { id: search; Layout.fillWidth: true; placeholderText: Language.text("Поиск сочетаний") }
    RowLayout {
        Layout.fillWidth: true
        VisageTextField { id: keys; placeholderText: "Super+Shift+A"; Layout.preferredWidth: 138 }
        VisageTextField { id: cmd; placeholderText: Language.text("Команда"); Layout.fillWidth: true }
        SettingButton {
            text: Language.text("Добавить")
            enabled: !job.running && !!keys.text.trim() && !!cmd.text.trim()
            onClicked: job.start(["shortcuts", "add", keys.text.trim(), cmd.text])
        }
    }
    SettingText { text: root.error; visible: !!text }
    Repeater {
        model: root.bindings.filter(binding => (binding.key + " " + binding.command).toLowerCase().includes(search.text.toLowerCase()))
        RowLayout {
            id: row
            Layout.fillWidth: true
            required property var modelData
            SettingText { text: row.modelData.key + " · " + row.modelData.command }
            SettingButton {
                visible: row.modelData.user
                text: Language.text("Изменить")
                onClicked: { keys.text = row.modelData.key; cmd.text = row.modelData.command; cmd.forceActiveFocus(); }
            }
            SettingButton {
                visible: row.modelData.user
                text: Language.text("Удалить")
                onClicked: job.start(["shortcuts", "remove", row.modelData.key])
            }
        }
    }
}
