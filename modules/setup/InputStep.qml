import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import "../settings/pages" as Pages
import "../settings/ui" as Ui

ColumnLayout {
    id: root
    spacing: Theme.spacing.md
    property int tab: 0
    LanguageChoice { Layout.fillWidth: true }
    Ui.RegionOptions { Layout.fillWidth: true }
    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: ["Клавиатура", "Мышь", "Тачпад"]
            Ui.SettingButton {
                required property int index
                required property string modelData
                text: Language.text(modelData)
                selected: root.tab === index
                onClicked: root.tab = index
            }
        }
    }
    Loader {
        Layout.fillWidth: true
        sourceComponent: [keyboard, mouse, touchpad][root.tab]
    }
    Component { id: keyboard; Pages.KeyboardPage {} }
    Component { id: mouse; Pages.MousePage {} }
    Component { id: touchpad; Pages.TouchpadPage {} }
}
