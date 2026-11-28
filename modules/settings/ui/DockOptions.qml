import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme

ColumnLayout {
    id: root

    readonly property bool dockEnabled: Config.appearance.get("bar.dockEnabled", false)

    VisageSwitch {
        text: Language.text("Показывать док")
        checked: root.dockEnabled
        onToggled: Config.appearance.set("bar.dockEnabled", checked)
    }

    RowLayout {
        visible: root.dockEnabled
        Layout.fillWidth: true
        SettingText { text: Language.text("Размер дока") }
        VisageSpinBox {
            from: 30
            to: 80
            value: Config.appearance.get("bar.dockSize", 42)
            onValueModified: Config.appearance.set("bar.dockSize", value)
        }
    }

    RowLayout {
        visible: root.dockEnabled
        Layout.fillWidth: true
        SettingText { text: Language.text("Расположение дока") }
        VisageComboBox {
            readonly property var sides: ["bottom", "top"]
            model: [Language.text("Снизу"), Language.text("Сверху")]
            currentIndex: sides.indexOf(Config.appearance.get("bar.dockSide", "bottom"))
            onActivated: index => Config.appearance.set("bar.dockSide", sides[index])
        }
    }

    RowLayout {
        visible: root.dockEnabled
        Layout.fillWidth: true
        SettingText { text: Language.text("Выравнивание дока") }
        VisageComboBox {
            readonly property var positions: ["left", "center", "right"]
            model: ["Слева", "По центру", "Справа"].map(label => Language.text(label))
            currentIndex: positions.indexOf(Config.appearance.get("bar.dockAlignment", "center"))
            onActivated: index => Config.appearance.set("bar.dockAlignment", positions[index])
        }
    }
}
