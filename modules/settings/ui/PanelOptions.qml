import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import Quickshell
import qs.core.config
import qs.core.theme

ColumnLayout {
    id: root
    readonly property var hiddenMonitors: Config.appearance.get("bar.hiddenMonitors", [])
    VisageSwitch {
        text: Language.text("Изогнутая панель от края экрана")
        checked: Config.appearance.get("bar.edgeFlow", false)
        onToggled: Config.appearance.set("bar.edgeFlow", checked)
    }
    SettingButton {
        text: Language.text("Часы и дата отдельно")
        selected: Config.splitClock
        onClicked: Config.appearance.set("bar.splitClock", !Config.splitClock)
    }
    VisageSwitch {
        text: Language.text("Разделители между элементами")
        checked: Config.appearance.get("bar.separators", false)
        onToggled: Config.appearance.set("bar.separators", checked)
    }
    SettingText { text: Language.text("Расположение панели"); color: Theme.textPrimary }
    RowLayout {
        SettingButton {
            text: Language.text("Сверху")
            selected: Config.appearance.get("bar.side", "top") === "top"
            onClicked: Config.appearance.set("bar.side", "top")
        }
        SettingButton {
            text: Language.text("Снизу")
            selected: Config.appearance.get("bar.side", "top") === "bottom"
            onClicked: Config.appearance.set("bar.side", "bottom")
        }
    }
    Repeater {
        model: [
            { key: "height", label: Language.text("Высота"), min: 24, max: 72, fallback: 40 },
            { key: "width", label: Language.text("Ширина панели, %"), min: 55, max: 100, fallback: 100 },
            { key: "margin", label: Language.text("Отступ панели"), min: 0, max: 24, fallback: 0 },
            { key: "radius", label: Language.text("Радиус углов"), min: 0, max: 36, fallback: Theme.radius.lg }
        ]
        RowLayout {
            id: row
            Layout.fillWidth: true
            required property var modelData
            SettingText { text: row.modelData.label }
            VisageSpinBox {
                from: row.modelData.min; to: row.modelData.max
                value: Config.appearance.get("bar." + row.modelData.key, row.modelData.fallback)
                onValueModified: Config.appearance.set("bar." + row.modelData.key, value)
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        enabled: !Config.appearance.get("bar.edgeFlow", false)
        SettingText { text: Language.text("Форма панели") }
        VisageComboBox {
            readonly property var shapes: ["islands", "flat", "rounded", "inner", "flare", "hug", "float"]
            model: ["Отдельные секции", "Прямые углы", "Все углы скруглены", "Со стороны рабочего стола", "Плавные края", "Обтекание экрана (ii)", "Парящая (ii)"].map(label => Language.text(label))
            currentIndex: Math.max(0, shapes.indexOf(Config.appearance.get("bar.shape", "islands")))
            onActivated: index => Config.appearance.set("bar.shape", shapes[index])
        }
    }
    BarLayoutEditor { Layout.fillWidth: true }
    VisageSwitch {
        text: Language.text("Автоскрытие панели")
        checked: Config.appearance.get("bar.autoHide", false)
        onToggled: Config.appearance.set("bar.autoHide", checked)
    }
    DockOptions { Layout.fillWidth: true }

    Repeater {
        model: Quickshell.screens
        VisageSwitch {
            required property var modelData
            text: modelData.name
            checked: !root.hiddenMonitors.includes(modelData.name)
            onToggled: Config.appearance.set("bar.hiddenMonitors", checked
                ? root.hiddenMonitors.filter(name => name !== modelData.name)
                : [...root.hiddenMonitors, modelData.name])
        }
    }
}
