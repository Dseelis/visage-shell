import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import Quickshell
import qs.core.config
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 10
    property var entries: []
    property string error: ""
    Component.onCompleted: job.start(["autostart"])
    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => { root.error = ""; root.entries = result; }
        onFailed: message => root.error = message
    }
    RowLayout {
        Layout.fillWidth: true
        VisageComboBox {
            id: apps
            Layout.fillWidth: true
            model: DesktopEntries.applications.values.filter(app => !app.noDisplay)
            textRole: "name"
        }
        SettingButton {
            text: Language.text("Добавить приложение")
            enabled: !job.running && apps.currentIndex >= 0
            onClicked: job.start(["autostart", "add-app", apps.model[apps.currentIndex].id])
        }
    }
    RowLayout {
        Layout.fillWidth: true
        VisageTextField { id: title; Layout.fillWidth: true; placeholderText: Language.text("Название") }
        VisageTextField { id: command; Layout.fillWidth: true; placeholderText: Language.text("Команда") }
        SettingButton {
            text: Language.text("Добавить")
            enabled: !job.running && !!title.text.trim() && !!command.text.trim()
            onClicked: job.start(["autostart", "add", title.text, command.text])
        }
    }
    SettingText { text: root.error; visible: !!text }
    Repeater {
        model: root.entries
        RowLayout {
            id: item
            required property var modelData
            Layout.fillWidth: true
            SettingText { text: item.modelData.name }
            SettingButton {
                text: item.modelData.enabled ? Language.text("Выключить") : Language.text("Включить")
                enabled: !job.running
                onClicked: job.start(["autostart", "toggle", item.modelData.id])
            }
            SettingButton {
                text: Language.text("Удалить")
                visible: item.modelData.user
                enabled: !job.running
                onClicked: job.start(["autostart", "remove", item.modelData.id])
            }
        }
    }
}
