import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme
import "../settings" as Settings
import "../settings/pages" as Pages
import "../settings/ui" as Ui

ApplicationWindow {
    id: root
    readonly property var primaryOutput: Quickshell.screens.find(item =>
        item.name === Config.appearance.get("monitors.primary", "")) ?? Quickshell.screens[0]
    screen: Qt.application.screens.find(item => item.name === primaryOutput?.name) ?? Qt.application.screens[0]
    visibility: Window.FullScreen
    title: "Visage Shell"
    color: Theme.background
    Behavior on color { ColorAnimation { duration: Theme.duration.normal } }

    property int step: 0
    property bool finishing: false
    readonly property bool blocked: !Config.appearance.loaded || (stage.item?.setupBusy ?? false)
    readonly property bool saving: Object.keys(Config.appearance.pending).length > 0
        || Object.keys(Config.appearance.inFlight).length > 0
    readonly property string error: Config.appearance.errorMessage
    readonly property var chapters: [
        { id: "welcome", title: "Добро пожаловать в Visage", detail: "Настройте рабочий стол под себя.", icon: "overview", page: welcome },
        { id: "restore", title: "Резервная копия", detail: "Продолжите с ранее сохранёнными настройками.", icon: "updates", page: restore },
        { id: "input", title: "Язык, регион и ввод", detail: "Выберите форматы региона и настройте устройства ввода.", icon: "devices", page: input },
        { id: "displays", title: "Мониторы", detail: "Выберите разрешение и масштаб. Неподтверждённые изменения будут отменены.", icon: "system", page: displays },
        { id: "network", title: "Подключение к сети", detail: "Подключитесь к сети Wi-Fi или продолжите без интернета.", icon: "connectivity", page: network },
        { id: "appearance", title: "Оформление", detail: "Выберите обои, из которых Visage подберёт цвета.", icon: "appearance", page: appearance },
        { id: "desktop", title: "Рабочий стол", detail: "Расположите панель, док и виджеты.", icon: "desktop", page: desktop },
        { id: "apps", title: "Установка программ", detail: "Выберите нужные программы перед установкой.", icon: "applications", page: apps },
        { id: "learn", title: "Первые шаги", detail: "В Niri окна располагаются в прокручиваемых колонках.", icon: "windows", page: learn },
        { id: "finish", title: "Всё готово", detail: "Настройки всегда можно изменить после запуска.", icon: "check", page: finish }
    ]
    readonly property var chapter: chapters[step]

    function moveTo(index) {
        if (!blocked && !finishing && index >= 0 && index < chapters.length)
            step = index;
    }

    function complete() {
        if (blocked)
            return;
        finishing = true;
        if (!Config.appearance.get("interface.setupCompleted", false))
            Config.appearance.set("interface.setupCompleted", true);
        Config.appearance.save();
        Qt.callLater(closeWhenSaved);
    }

    function closeWhenSaved() {
        if (finishing && !saving && !error) {
            console.info("Visage First Setup: completed");
            Qt.quit();
        }
    }

    onStepChanged: console.info("Visage First Setup: " + chapter.id)
    onSavingChanged: Qt.callLater(closeWhenSaved)
    onErrorChanged: Qt.callLater(closeWhenSaved)
    onClosing: event => {
        event.accepted = !blocked && !saving && (!finishing || !error);
        if (event.accepted && !finishing)
            Qt.callLater(() => Qt.quit());
    }
    Component.onCompleted: console.info("Visage First Setup: opened")

    Rectangle {
        objectName: "visageSetupLayout"
        anchors.fill: parent
        color: root.color

        GridLayout {
            id: grid
            anchors.fill: parent
            anchors.margins: Math.max(18, Math.min(44, root.width * 0.035))
            columns: root.width >= 810 ? 2 : 1
            columnSpacing: 32
            rowSpacing: 14

            SetupArt {
                Layout.fillWidth: true
                Layout.fillHeight: root.width >= 810
                Layout.preferredHeight: root.width >= 810 ? 1 : Math.min(150, root.height * 0.2)
                Layout.preferredWidth: grid.columns === 2 ? (grid.width - grid.columnSpacing) * 0.45 : grid.width
                Layout.maximumWidth: Layout.preferredWidth
                chapter: root.chapter.id
                symbol: root.chapter.icon
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: grid.columns === 2 ? (grid.width - grid.columnSpacing) * 0.55 : grid.width
                Layout.maximumWidth: Layout.preferredWidth
                Layout.minimumWidth: 0
                spacing: Theme.spacing.md

                RowLayout {
                    Layout.fillWidth: true
                    Ui.SettingText {
                        text: "Visage Shell"
                        color: Theme.primary
                        font.weight: Font.DemiBold
                    }
                    Ui.SettingText {
                        Layout.fillWidth: false
                        text: (root.step + 1) + " / " + root.chapters.length
                    }
                }

                ProgressBar {
                    id: progress
                    Layout.fillWidth: true
                    from: 0
                    to: root.chapters.length
                    value: root.step + 1
                    Accessible.name: Language.text("Ход настройки")
                    background: Rectangle {
                        implicitHeight: 5
                        radius: 3
                        color: Theme.surfaceContainer
                    }
                    contentItem: Item {
                        implicitHeight: 5
                        Rectangle {
                            width: progress.visualPosition * parent.width
                            height: parent.height
                            radius: 3
                            color: Theme.primary
                            Behavior on width { NumberAnimation { duration: Theme.duration.normal; easing.type: Theme.easing } }
                        }
                    }
                }

                Text {
                    objectName: "setupTitle"
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    text: Language.text(root.chapter.title)
                    wrapMode: Text.WordWrap
                    color: Theme.textPrimary
                    renderType: Text.NativeRendering
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.min(Theme.displaySize, root.width >= 1000 ? 46 : 34)
                    font.weight: Font.DemiBold
                }
                Ui.SettingText { text: Language.text(root.chapter.detail) }

                ScrollView {
                    id: scroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: availableWidth
                    contentHeight: Math.max(0, stage.item?.implicitHeight ?? 0)
                    clip: true
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    StageTransition {
                        id: stage
                        width: scroll.availableWidth
                        height: Math.max(0, item?.implicitHeight ?? 0)
                        page: root.chapter.page
                        enabled: Config.appearance.loaded && !root.finishing
                    }
                    Connections {
                        target: root
                        function onStepChanged() { scroll.contentItem.contentY = 0; }
                    }
                }

                Ui.SettingText {
                    visible: !!root.error
                    text: root.error
                    color: Theme.error
                }

                GridLayout {
                    id: footer
                    Layout.fillWidth: true
                    columns: width >= 580 ? 2 : 1
                    columnSpacing: 6
                    rowSpacing: 4

                    Flow {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: 5
                        TonalButton {
                            visible: root.step > 0
                            symbol: "back"
                            text: Language.text("Назад")
                            enabled: !root.blocked && !root.finishing
                            onClicked: root.moveTo(root.step - 1)
                        }
                        TonalButton {
                            quiet: true
                            text: Language.text("Пропустить настройку")
                            enabled: !root.blocked && !root.finishing
                            onClicked: root.complete()
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        spacing: 4
                        Item { Layout.fillWidth: true }
                        TonalButton {
                            quiet: true
                            visible: root.step > 0 && root.step < root.chapters.length - 1
                            text: Language.text("Пропустить этап")
                            enabled: !root.blocked && !root.finishing
                            onClicked: root.moveTo(root.step + 1)
                        }
                        TonalButton {
                            filled: true
                            symbol: root.step === root.chapters.length - 1 ? "check" : "forward"
                            text: Language.text(root.finishing ? (root.error ? "Повторить" : "Сохранение…")
                                : root.step === root.chapters.length - 1 ? "На рабочий стол" : root.step === 0 ? "Начать" : "Далее")
                            enabled: !root.blocked && (!root.finishing || !!root.error)
                            onClicked: root.finishing || root.step === root.chapters.length - 1
                                ? root.complete() : root.moveTo(root.step + 1)
                        }
                    }
                }
            }
        }
    }

    Component { id: welcome; LanguageChoice {} }
    Component { id: restore; RestoreStep {} }
    Component { id: input; InputStep {} }
    Component { id: displays; Pages.MonitorsPage {} }
    Component { id: network; Pages.NetworkPage {} }
    Component { id: appearance; AppearanceStep {} }
    Component { id: desktop; DesktopStep {} }
    Component {
        id: apps
        Settings.SetupApps { readonly property bool setupBusy: installing }
    }
    Component { id: learn; LearnStep {} }
    Component { id: finish; Ui.ReleaseSettings {} }
}
