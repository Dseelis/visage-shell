import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import Quickshell
import qs.core.config
import "../ui"

ColumnLayout {
    id: root
    spacing: 10
    readonly property var pinned: Config.appearance.get("launcher.pinned", [])
    VisageComboBox {
        id: picker
        Layout.fillWidth: true
        model: DesktopEntries.applications.values.filter(app => !app.noDisplay && !root.pinned.includes(app.id))
        textRole: "name"
    }
    SettingButton {
        text: Language.text("Закрепить")
        enabled: picker.currentIndex >= 0
        onClicked: Config.appearance.set("launcher.pinned", root.pinned.concat(picker.model[picker.currentIndex].id))
    }
    Repeater {
        model: root.pinned
        RowLayout {
            id: row
            Layout.fillWidth: true
            required property string modelData
            SettingText { text: DesktopEntries.byId(row.modelData)?.name || row.modelData }
            SettingButton {
                text: Language.text("Удалить")
                onClicked: Config.appearance.set("launcher.pinned", root.pinned.filter(id => id !== row.modelData))
            }
        }
    }
}
