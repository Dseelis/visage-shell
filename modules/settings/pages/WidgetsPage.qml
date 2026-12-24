import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    signal openPage(string page)
    signal widgetEditorRequested()
    property bool panel: false
    spacing: Theme.spacing.md

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        SettingButton {
            Layout.fillWidth: true
            text: Language.text("Рабочий стол")
            selected: !root.panel
            onClicked: root.panel = false
        }

        SettingButton {
            Layout.fillWidth: true
            text: Language.text("Панель и трей")
            selected: root.panel
            onClicked: root.panel = true
        }
    }

    SettingButton {
        Layout.fillWidth: true
        visible: !root.panel
        filled: true
        text: Language.text("Открыть редактор рабочего стола")
        onClicked: root.widgetEditorRequested()
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: root.panel ? barEditor : Theme.amaterasu ? ryokuEditor : desktopEditor
    }

    Component { id: barEditor; BarLayoutEditor {} }
    Component { id: desktopEditor; DesktopWidgetEditor {} }
    Component { id: ryokuEditor; RyokuWidgetSettings {} }
}
