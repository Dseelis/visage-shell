import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import "../settings/ui" as Ui
import "../../core/config/BarAppearance.js" as Appearance
import "../../core/config/BarLayout.js" as LayoutModel

ColumnLayout {
    id: root
    spacing: Theme.spacing.md
    property int tab: 0

    Ui.SettingButton {
        text: "Visage Default"
        onClicked: {
            const bar = Config.appearance.get("bar", {});
            Config.appearance.set("bar", Object.assign({}, bar, Appearance.defaultSettings, {
                items: Config.defaultBarItems, side: "top", zones: {}, customLayout: false,
                layoutIncludesShell: true
            }));
        }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: ["Панель и трей", "Док", "Меню приложений", "Виджеты"]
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
        sourceComponent: [bar, dock, launcher, widgets][root.tab]
    }
    Component { id: bar; Ui.PanelOptions { section: "placement" } }
    Component { id: dock; Ui.DockOptions {} }
    Component {
        id: launcher
        Ui.VisageSwitch {
            text: Language.text("Кнопка меню приложений в панели")
            checked: Config.barItems.includes("launcher")
            onToggled: {
                const lanes = LayoutModel.arrange(Config.barItems, id => Config.barZone(id));
                const next = LayoutModel.move(lanes, "launcher", checked ? "left" : "hidden", null);
                if (next)
                    Config.setBarLayout(next);
            }
        }
    }
    Component { id: widgets; Ui.RyokuWidgetSettings {} }
}
