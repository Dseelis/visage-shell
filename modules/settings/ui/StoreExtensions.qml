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

    SettingText { visible: root.filtered.length > 0; text: Language.text("Запуск внешних расширений недоступен до подключения песочницы.") }

    SettingText {
        visible: !!text
        text: root.error || (root.loading ? Language.text("Загрузка…")
            : !root.showLyrics && !root.showCat && !root.showKanji && !root.filtered.length ? Language.text("Ничего не найдено") : "")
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
