import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.modules.ryoku.desktop.Singletons as Ryoku

ColumnLayout {
    id: root

    readonly property var labels: ({
        clock: "Часы на рабочем столе",
        calendar: "Календарь",
        stats: "Состояние системы",
        notes: "Заметки",
        dayprogress: "Ход дня",
        shape: "Фигура",
        ailimits: "AI Лимиты"
    })

    SettingText { text: Language.text("Перемещайте виджеты мышью. Ctrl и колесо меняют размер.") }

    Repeater {
        model: Ryoku.Config.types
        RowLayout {
            required property string modelData
            Layout.fillWidth: true

            VisageSwitch {
                Layout.fillWidth: true
                text: Language.text(root.labels[modelData])
                checked: !!Ryoku.Config.get(modelData + "Enabled")
                onToggled: Ryoku.Config.setFor("", modelData + "Enabled", checked)
            }
            VisageSwitch {
                text: Language.text("Закрепить")
                visible: !!Ryoku.Config.get(modelData + "Enabled")
                checked: !!Ryoku.Config.get(modelData + "Locked")
                onToggled: Ryoku.Config.setFor("", modelData + "Locked", checked)
            }
        }
    }

    RowLayout {
        SettingText { text: Language.text("Дизайн часов") }
        VisageComboBox {
            model: ["digital", "minimal", "analog", "flip", "rings", "bighour", "metal",
                "goodnight", "grand", "column", "outline", "banner"]
            currentIndex: model.indexOf(Ryoku.Config.clockDesign)
            onActivated: index => Ryoku.Config.setFor("", "clockDesign", model[index])
        }
    }
    RowLayout {
        SettingText { text: Language.text("Календарь") }
        VisageComboBox {
            model: ["paper", "glass"]
            currentIndex: model.indexOf(Ryoku.Config.get("calendarStyle"))
            onActivated: index => Ryoku.Config.setFor("", "calendarStyle", model[index])
        }
    }
    RowLayout {
        SettingText { text: Language.text("Ход дня") }
        VisageComboBox {
            model: ["ring", "arc"]
            currentIndex: model.indexOf(Ryoku.Config.dayprogressStyle)
            onActivated: index => Ryoku.Config.setFor("", "dayprogressStyle", model[index])
        }
    }
    RowLayout {
        SettingText { text: Language.text("Фигура") }
        VisageComboBox {
            model: ["dot", "ring", "diamond", "square"]
            currentIndex: model.indexOf(Ryoku.Config.shapeKind)
            onActivated: index => Ryoku.Config.setFor("", "shapeKind", model[index])
        }
    }
}
