import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.services
import qs.core.theme
import qs.core.utils

ColumnLayout {
    id: root

    property string query: ""
    readonly property string lyricsTitle: Language.text("Лирика в баре")
    readonly property string lyricsDescription: Language.text("Синхронный текст песни в панели. Для поиска онлайн Visage отправляет в LRCLIB название, исполнителя, альбом и длительность трека.")
    readonly property bool showLyrics: [lyricsTitle, lyricsDescription, "lyrics lrc музыка пісні"]
        .some(value => value.toLocaleLowerCase().includes(query.trim().toLocaleLowerCase()))
    readonly property string catTitle: Language.text("Кот-индикатор ЦП")
    readonly property string catDescription: Language.text("Кот на панели меняет шаг по загрузке процессора. Нажмите на него, чтобы увидеть процент.")
    readonly property bool showCat: [catTitle, catDescription, "cat cpu кот кіт"]
        .some(value => value.toLocaleLowerCase().includes(query.trim().toLocaleLowerCase()))
    readonly property string kanjiTitle: Language.text("Кандзи рабочих столов")
    readonly property string kanjiDescription: Language.text("Показывает 一, 二, 三 вместо 1, 2, 3 на панели.")
    readonly property bool showKanji: [kanjiTitle, kanjiDescription, "kanji workspace японский 日本語"]
        .some(value => value.toLocaleLowerCase().includes(query.trim().toLocaleLowerCase()))
    readonly property string winterTitle: Language.text("Зимний режим")
    readonly property string winterDescription: Language.text("Добавляет снег на слое обоев и опциональную невысокую насыпь внизу экрана.")
    readonly property bool showWinter: [winterTitle, winterDescription, "winter mode snow снег сніг зима сугроб насыпь"]
        .some(value => value.toLocaleLowerCase().includes(query.trim().toLocaleLowerCase()))
    property bool winterSettingsOpen: false
    property var installed: []
    property string error: ""
    readonly property bool loading: job.running
    readonly property var filtered: {
        const term = query.trim().toLocaleLowerCase();
        return installed.filter(entry => [entry.name, entry.version, ...entry.permissions]
            .some(value => value.toLocaleLowerCase().includes(term)));
    }

    function refresh() {
        error = "";
        job.start(["extensions"]);
    }

    Component.onCompleted: refresh()

    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => root.installed = result
        onFailed: message => root.error = message
    }

    Rectangle {
        visible: root.showLyrics
        Layout.fillWidth: true
        implicitHeight: lyricsDetails.implicitHeight + 20
        radius: Theme.radius.md
        color: Theme.surfaceVariant

        ColumnLayout {
            id: lyricsDetails
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
            spacing: Theme.spacing.md
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    SettingText {
                        text: root.lyricsTitle
                        color: Theme.textPrimary
                        font.weight: Font.DemiBold
                    }
                    SettingText { text: root.lyricsDescription }
                }
                VisageSwitch {
                    checked: BarLyricsService.enabled
                    Accessible.name: root.lyricsTitle
                    onToggled: Config.appearance.set("bar.lyricsEnabled", checked)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: BarLyricsService.enabled

                SettingText { text: Language.text("Лирика на панели") }
                VisageComboBox {
                    readonly property var zones: ["left", "center", "right"]
                    model: [Language.text("Слева"), Language.text("По центру"), Language.text("Справа")]
                    Accessible.name: Language.text("Лирика на панели")
                    currentIndex: Math.max(0, zones.indexOf(Config.appearance.get("bar.lyricsZone", "left")))
                    onActivated: index => Config.appearance.set("bar.lyricsZone", zones[index])
                }
            }
        }
    }

    Rectangle {
        visible: root.showCat
        Layout.fillWidth: true
        implicitHeight: catDetails.implicitHeight + 20
        radius: Theme.radius.md
        color: Theme.surfaceVariant

        RowLayout {
            id: catDetails
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
            spacing: Theme.spacing.md

            ColumnLayout {
                Layout.fillWidth: true
                SettingText {
                    text: root.catTitle
                    color: Theme.textPrimary
                    font.weight: Font.DemiBold
                }
                SettingText { text: root.catDescription }
            }
            VisageSwitch {
                checked: Config.appearance.get("bar.cpuCatEnabled", false)
                Accessible.name: root.catTitle
                onToggled: Config.appearance.set("bar.cpuCatEnabled", checked)
            }
        }
    }

    Rectangle {
        visible: root.showKanji
        Layout.fillWidth: true
        implicitHeight: kanjiDetails.implicitHeight + 20
        radius: Theme.radius.md
        color: Theme.surfaceVariant

        RowLayout {
            id: kanjiDetails
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
            spacing: Theme.spacing.md

            ColumnLayout {
                Layout.fillWidth: true
                SettingText {
                    text: root.kanjiTitle
                    color: Theme.textPrimary
                    font.weight: Font.DemiBold
                }
                SettingText { text: root.kanjiDescription }
            }
            VisageSwitch {
                checked: Config.appearance.get("bar.workspaceKanji", false)
                Accessible.name: root.kanjiTitle
                onToggled: Config.appearance.set("bar.workspaceKanji", checked)
            }
        }
    }

    Rectangle {
        visible: root.showWinter
        Layout.fillWidth: true
        implicitHeight: winterDetails.implicitHeight + 20
        radius: Theme.radius.md
        color: Theme.surfaceVariant

        ColumnLayout {
            id: winterDetails
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                ColumnLayout {
                    Layout.fillWidth: true
                    SettingText {
                        text: root.winterTitle
                        color: Theme.textPrimary
                        font.weight: Font.DemiBold
                    }
                    SettingText { text: root.winterDescription }
                }

                SettingButton {
                    text: Language.text("Настройки")
                    selected: root.winterSettingsOpen
                    Accessible.checkable: true
                    Accessible.checked: selected
                    onClicked: root.winterSettingsOpen = !root.winterSettingsOpen
                }

                VisageSwitch {
                    checked: Config.appearance.get("wallpaper.winterMode", false)
                    Accessible.name: root.winterTitle
                    onToggled: Config.appearance.set("wallpaper.winterMode", checked)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.winterSettingsOpen
                spacing: Theme.spacing.sm

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.borderSubtle
                }

                RowLayout {
                    Layout.fillWidth: true

                    ColumnLayout {
                        Layout.fillWidth: true
                        SettingText {
                            text: Language.text("Насыпь снега внизу экрана")
                            color: Theme.textPrimary
                        }
                        SettingText {
                            text: Language.text("Невысокий сугроб вдоль нижней кромки слоя обоев.")
                        }
                    }

                    VisageSwitch {
                        checked: Config.appearance.get("wallpaper.winterDrift", false)
                        Accessible.name: Language.text("Насыпь снега внизу экрана")
                        onToggled: Config.appearance.set("wallpaper.winterDrift", checked)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: Config.appearance.get("wallpaper.winterDrift", false)

                    SettingText {
                        Layout.fillWidth: true
                        text: Language.text("Высота насыпи (пикс.)")
                        color: Theme.textPrimary
                    }

                    VisageSpinBox {
                        from: 12
                        to: 80
                        stepSize: 2
                        value: Math.round(Config.appearance.get("wallpaper.winterDriftHeight", 28))
                        Accessible.name: Language.text("Высота насыпи (пикс.)")
                        onValueModified: Config.appearance.set("wallpaper.winterDriftHeight", value)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    ColumnLayout {
                        Layout.fillWidth: true
                        SettingText {
                            text: Language.text("Снег на окнах")
                            color: Theme.textPrimary
                        }
                        SettingText {
                            text: Language.text("Оседает на верхнем крае окон. Проведите мышкой, чтобы стряхнуть.")
                        }
                    }

                    VisageSwitch {
                        checked: Config.appearance.get("wallpaper.winterWindowSnow", false)
                        Accessible.name: Language.text("Снег на окнах")
                        onToggled: Config.appearance.set("wallpaper.winterWindowSnow", checked)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    SettingText {
                        Layout.fillWidth: true
                        text: Language.text("Количество снежинок")
                        color: Theme.textPrimary
                    }

                    VisageSpinBox {
                        from: 10
                        to: 120
                        stepSize: 5
                        value: Math.round(Config.appearance.get("wallpaper.winterIntensity", 45))
                        Accessible.name: Language.text("Количество снежинок")
                        onValueModified: Config.appearance.set("wallpaper.winterIntensity", value)
                    }
                }
            }
        }
    }

    SettingText { visible: root.filtered.length > 0; text: Language.text("Запуск внешних расширений недоступен до подключения песочницы.") }

    SettingText {
        visible: !!text
        text: root.error || (root.loading ? Language.text("Загрузка…")
            : !root.showLyrics && !root.showCat && !root.showKanji && !root.showWinter && !root.filtered.length ? Language.text("Ничего не найдено") : "")
        color: root.error ? Theme.error : Theme.textSecondary
    }

    Repeater {
        model: root.filtered
        Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: details.implicitHeight + 20
            radius: Theme.radius.md
            color: Theme.surfaceVariant

            ColumnLayout {
                id: details
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                SettingText {
                    text: [modelData.name, modelData.version].filter(Boolean).join(" · ")
                    color: Theme.textPrimary
                    font.weight: Font.DemiBold
                }
                SettingText {
                    visible: !!text
                    text: modelData.permissions.join(", ")
                }
            }
        }
    }
}
