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
    readonly property bool setupBusy: page.item?.busy ?? false

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: ["Тема и акцент", "Обои", "Курсор"]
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
        id: page
        Layout.fillWidth: true
        sourceComponent: [theme, wallpaper, cursor][root.tab]
    }
    Component {
        id: theme
        ColumnLayout {
            spacing: Theme.spacing.sm
            readonly property bool busy: iconOptions.busy

            Flow {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: [["light", "Светлая"], ["dark", "Тёмная"], ["system", "Системная"]]
                    Ui.SettingButton {
                        required property var modelData
                        text: Language.text(modelData[1])
                        selected: Theme.mode === modelData[0]
                        onClicked: Theme.setMode(modelData[0])
                    }
                }
            }
            Ui.VisageSwitch {
                text: Language.text("Цвет из обоев")
                checked: Theme.accentMode === "wallpaper"
                onToggled: Theme.setAccentMode(checked ? "wallpaper" : "default")
            }
            Ui.VisageSwitch {
                text: Language.text("Анимации интерфейса")
                checked: Theme.motionLevel !== "none"
                onToggled: Config.appearance.set("motion.level", checked ? "all" : "none")
            }
            Pages.SurfacesPage {}
            Ui.IconThemeOptions { id: iconOptions; Layout.fillWidth: true }
        }
    }
    Component { id: wallpaper; Pages.WallpaperPage {} }
    Component { id: cursor; Pages.CursorPage {} }
}
