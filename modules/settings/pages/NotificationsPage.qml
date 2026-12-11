import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.services
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        VisageSwitch {
            text: Language.text("Не беспокоить")
            checked: NotificationCenter.manualDnd
            onToggled: Config.appearance.set("notifications.dnd", checked)
        }
        SettingButton { text: Language.text("Очистить историю"); onClicked: NotificationCenter.history = [] }
    }
    VisageSwitch {
        text: Language.text("Не беспокоить, когда игра в фокусе")
        checked: Config.appearance.get("notifications.dndInGames", true)
        onToggled: Config.appearance.set("notifications.dndInGames", checked)
    }
    SettingText {
        visible: NotificationCenter.gameDnd
        text: Language.text("Режим «Не беспокоить» включён для игры.")
    }
    RowLayout {
        Layout.fillWidth: true
        SettingText { text: Language.text("Время показа, секунд") }
        VisageSpinBox {
            from: 1; to: 30
            value: Config.appearance.get("notifications.timeout", 5)
            onValueModified: Config.appearance.set("notifications.timeout", value)
        }
    }
    VisageComboBox {
        model: [Language.text("Справа"), Language.text("Слева")]
        currentIndex: Config.appearance.get("notifications.position", "right") === "left" ? 1 : 0
        Accessible.name: Language.text("Положение уведомлений")
        onActivated: index => Config.appearance.set("notifications.position", index ? "left" : "right")
    }
    VisageComboBox {
        id: appFilter
        Layout.fillWidth: true
        model: [Language.text("Все приложения")].concat([...new Set(NotificationCenter.history.map(item => item.app).filter(Boolean))])
    }
    Repeater {
        model: NotificationCenter.history.filter(item => appFilter.currentIndex <= 0 || item.app === appFilter.currentText)
        RowLayout {
            id: entry
            Layout.fillWidth: true
            required property var modelData
            SettingText { text: [entry.modelData.app, entry.modelData.title, entry.modelData.body].filter(Boolean).join("\n"); maximumLineCount: 5 }
            SettingButton {
                readonly property bool muted: NotificationCenter.mutedApps.includes(entry.modelData.app)
                text: muted ? Language.text("Включить") : Language.text("Заглушить")
                visible: !!entry.modelData.app
                onClicked: Config.appearance.set("notifications.mutedApps", muted
                    ? NotificationCenter.mutedApps.filter(app => app !== entry.modelData.app)
                    : NotificationCenter.mutedApps.concat(entry.modelData.app))
            }
        }
    }
}
