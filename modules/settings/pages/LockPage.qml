import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 10
    property var options: ({})
    Component.onCompleted: job.start(["capabilities"])
    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => root.options = result.tools
    }
    SettingText {
        visible: root.options.swaylock !== true
        text: Language.text("Для блокировки экрана требуется swaylock.")
    }
    Repeater {
        model: [
            { key: "lock", label: Language.text("Блокировка экрана"), enabled: root.options.swaylock === true },
            { key: "displayOff", label: Language.text("Выключение экрана"), enabled: true },
            { key: "suspend", label: Language.text("Автоматический сон"), enabled: true }
        ]
        RowLayout {
            id: row
            required property var modelData
            Layout.fillWidth: true
            SettingText { text: row.modelData.label }
            VisageSpinBox {
                from: 0
                to: 180
                enabled: row.modelData.enabled
                editable: true
                value: Config.appearance.get("idle." + row.modelData.key, 0)
                onValueModified: Config.appearance.set("idle." + row.modelData.key, value)
            }
        }
    }
    SettingText { text: Language.text("Время в минутах. Ноль отключает действие.") }
}
