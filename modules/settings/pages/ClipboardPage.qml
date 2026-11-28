import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 8
    property var tools: null
    Component.onCompleted: job.start(["capabilities"])
    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => root.tools = result.tools
    }
    VisageSwitch {
        text: Language.text("Приватный режим")
        checked: Config.appearance.get("clipboard.privateMode", true)
        enabled: root.tools?.["wl-paste"] === true
        onToggled: Config.appearance.set("clipboard.privateMode", checked)
    }
    SettingText {
        text: root.tools?.["wl-paste"] === false ? Language.text("Требуется wl-clipboard.") : ""
        visible: !!text
    }
    Repeater {
        model: [
            { key: "limit", label: Language.text("Количество записей"), min: 1, max: 100, fallback: 30 },
            { key: "days", label: Language.text("Срок хранения, дней"), min: 1, max: 90, fallback: 7 }
        ]
        RowLayout {
            id: row
            required property var modelData
            Layout.fillWidth: true
            SettingText { text: row.modelData.label }
            VisageSpinBox {
                from: row.modelData.min
                to: row.modelData.max
                editable: true
                value: Config.appearance.get("clipboard." + row.modelData.key, row.modelData.fallback)
                onValueModified: Config.appearance.set("clipboard." + row.modelData.key, value)
            }
        }
    }
}
