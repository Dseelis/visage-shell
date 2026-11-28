import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import qs.core.config
import qs.core.theme

Rectangle {
    id: root
    readonly property var options: Config.appearance.get("theme.amaterasu", {})
    readonly property string wallpaper: Config.appearance.get("wallpaper.path", "")

    function setOption(key, value) {
        if (options[key] !== value)
            Config.appearance.set("theme.amaterasu." + key, value);
    }

    function preset(detailed) {
        Config.appearance.set("theme.amaterasu", Object.assign({}, options, {
            overviewVitals: detailed, desktopClock: true, desktopVitals: detailed
        }));
    }

    implicitHeight: contents.implicitHeight + 2 * Theme.spacing.lg
    color: Theme.surfaceVariant
    radius: Theme.radius.md
    border.color: Theme.borderSubtle
    border.width: Theme.borderWidth

    ColumnLayout {
        id: contents
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
        spacing: Theme.spacing.sm

        SettingText {
            text: Language.text("Профиль системы")
            color: Theme.textPrimary
            font.family: Theme.headingFamily
            font.pixelSize: Theme.fontSize.xxl
        }

        RowLayout {
            Layout.fillWidth: true
            SettingButton {
                Layout.fillWidth: true
                text: Language.text("Минимализм")
                onClicked: root.preset(false)
            }
            SettingButton {
                Layout.fillWidth: true
                text: Language.text("Досье")
                onClicked: root.preset(true)
            }
        }

        VisageTextField {
            Layout.fillWidth: true
            Accessible.name: Language.text("Имя профиля")
            placeholderText: Language.text("Имя профиля")
            text: root.options.name ?? ""
            maximumLength: 80
            onEditingFinished: root.setOption("name", text.trim())
        }

        VisageTextField {
            Layout.fillWidth: true
            Accessible.name: Language.text("Путь к иллюстрации профиля")
            placeholderText: Language.text("Путь к иллюстрации профиля")
            text: root.options.hero ?? ""
            font.family: Theme.fontMono
            onEditingFinished: root.setOption("hero", text.trim())
        }

        RowLayout {
            Layout.fillWidth: true
            SettingButton {
                Layout.fillWidth: true
                text: Language.text("Использовать текущие обои")
                enabled: !!root.wallpaper
                onClicked: root.setOption("hero", root.wallpaper)
            }
            SettingButton {
                Layout.fillWidth: true
                text: Language.text("Стандартная иллюстрация")
                enabled: !!root.options.hero
                onClicked: root.setOption("hero", "")
            }
        }

        Repeater {
            model: [
                { key: "overviewVitals", title: "Показатели в обзоре", fallback: true },
                { key: "desktopClock", title: "Часы на рабочем столе", fallback: true },
                { key: "desktopVitals", title: "Показатели на рабочем столе", fallback: true },
                { key: "wallpaperPreview", title: "Предпросмотр обоев при прокрутке", fallback: false }
            ]
            VisageSwitch {
                required property var modelData
                Layout.fillWidth: true
                text: Language.text(modelData.title)
                checked: root.options[modelData.key] ?? modelData.fallback
                onToggled: root.setOption(modelData.key, checked)
            }
        }
    }
}
