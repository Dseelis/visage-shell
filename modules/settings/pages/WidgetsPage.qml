import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    signal openPage(string page)
    signal widgetEditorRequested()
    spacing: Theme.spacing.md

    SettingsCard {
        Layout.fillWidth: true
        implicitHeight: actions.implicitHeight + 28

        Flow {
            id: actions
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 6

            SettingButton {
                symbol: "desktop"
                filled: true
                text: Language.text("Открыть редактор рабочего стола")
                onClicked: root.widgetEditorRequested()
            }
            SettingButton {
                symbol: "applications"
                text: Language.text("Панель и трей")
                onClicked: root.openPage("panel")
            }
        }
    }

    Loader {
        Layout.fillWidth: true
        sourceComponent: Theme.visageStyle ? ryokuEditor : desktopEditor
    }

    Component { id: desktopEditor; DesktopWidgetEditor {} }
    Component { id: ryokuEditor; RyokuWidgetSettings {} }
}
