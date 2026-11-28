import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.theme
import "pages" as Pages
import "ui"

OverlayWindow {
    id: root

    required property bool firstRun
    property int step: 0
    property bool finishing: false
    readonly property bool installing: appStep.item?.installing ?? false
    readonly property var steps: [["Язык интерфейса", "Выберите язык Visage Shell."], ["Клавиатура", "Добавьте раскладки и выберите сочетание для их переключения."], ["Тема оформления", "Выберите светлую или тёмную палитру Amaterasu."], ["Обои", "Выберите изображение для общего фона рабочего стола."], ["Виджеты", "Выберите, что будет видно на рабочем столе."], ["Установка программ", "Выберите профиль или отметьте программы вручную. Этот шаг можно пропустить."], ["Приложения по умолчанию", "Выберите браузер и другие приложения по умолчанию."], ["Готово", "Нажмите «Готово», чтобы вернуться к рабочему столу. Мастер можно снова открыть из раздела «О системе»."]]
    readonly property bool saving: Object.keys(Config.appearance.pending).length > 0 || Object.keys(Config.appearance.inFlight).length > 0
    readonly property string saveError: Config.appearance.errorMessage
    readonly property string wallpaperPath: Config.appearance.get("wallpaper.path", "")

    dismissOnOutsideClick: false
    dismissOnEscape: !firstRun && !finishing && !installing

    function finish() {
        if (!Config.appearance.get("interface.setupCompleted", false))
            Config.appearance.set("interface.setupCompleted", true);
        finishing = true;
        Config.appearance.save();
        closeIfSaved();
    }

    function closeIfSaved() {
        if (finishing && !saving && !saveError)
            closeRequested();
    }

    onSavingChanged: Qt.callLater(root.closeIfSaved)
    onSaveErrorChanged: Qt.callLater(root.closeIfSaved)

    FileDialog {
        id: picker
        title: Language.text("Выбрать изображение")
        options: FileDialog.DontUseNativeDialog
        nameFilters: [Language.text("Изображения") + " (*.png *.jpg *.jpeg *.webp *.avif *.bmp *.gif)"]
        onAccepted: {
            const url = selectedFile.toString();
            if (url.startsWith("file:///"))
                Config.appearance.set("wallpaper.path", decodeURIComponent(url.slice(7)));
        }
    }

    Rectangle {
        width: Math.min(760, Math.max(1, root.width - 32))
        height: Math.min(680, Math.max(1, root.height - 32))
        radius: Theme.radius.xl
        color: Theme.background
        border.color: Theme.borderStrong
        border.width: Theme.borderWidth

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            spacing: 16

            RowLayout {
                Layout.fillWidth: true

                SettingText {
                    text: Language.text("Настройка Visage Shell")
                    color: Theme.primary
                    font.weight: Font.DemiBold
                }
                SettingText {
                    Layout.fillWidth: false
                    text: (root.step + 1) + " / " + root.steps.length
                }
            }

            ProgressBar {
                Layout.fillWidth: true
                from: 0
                to: root.steps.length
                value: root.step + 1
            }

            Flickable {
                id: scroll

                enabled: !root.finishing && !root.installing
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: body.implicitHeight
                clip: true
                ScrollBar.vertical: ScrollBar {}

                ColumnLayout {
                    id: body
                    width: Math.max(0, scroll.width - 12)
                    spacing: 14

                    SettingText {
                        text: Language.text(root.steps[root.step][0])
                        color: Theme.textPrimary
                        font.pixelSize: 28 * Theme.textScale
                        font.weight: Font.DemiBold
                    }
                    SettingText {
                        text: Language.text(root.steps[root.step][1])
                    }

                    Loader {
                        Layout.fillWidth: true
                        visible: !!item
                        sourceComponent: [languageStep, keyboardStep, themeStep, wallpaperStep, widgetsStep, null, defaultsStep][root.step] ?? null
                    }

                    Loader {
                        id: appStep

                        Layout.fillWidth: true
                        visible: root.step === 5
                        property bool visited: false
                        active: visible || visited
                        onLoaded: visited = true
                        sourceComponent: SetupApps {}
                    }
                }

                Connections {
                    target: root
                    function onStepChanged() {
                        scroll.contentY = 0;
                    }
                }
            }

            SettingText {
                visible: root.finishing && !!root.saveError
                text: root.saveError
                color: Theme.error
            }

            RowLayout {
                Layout.fillWidth: true

                SettingButton {
                    text: Language.text(root.firstRun ? "Пропустить настройку" : "Закрыть")
                    quiet: true
                    enabled: !root.finishing && !root.installing
                    onClicked: root.firstRun ? root.finish() : root.closeRequested()
                }
                Item {
                    Layout.fillWidth: true
                }
                SettingButton {
                    text: Language.text("Назад")
                    visible: root.step > 0
                    enabled: !root.finishing && !root.installing
                    onClicked: root.step--
                }
                SettingButton {
                    filled: true
                    text: Language.text(root.finishing ? (root.saveError ? "Повторить" : "Сохранение…") : root.step === root.steps.length - 1 ? "Готово" : "Далее")
                    enabled: !root.installing && (!root.finishing || !!root.saveError)
                    onClicked: {
                        if (root.finishing)
                            Config.appearance.save();
                        else if (root.step === root.steps.length - 1)
                            root.finish();
                        else
                            root.step++;
                    }
                }
            }
        }
    }

    Component {
        id: languageStep

        ColumnLayout {
            Repeater {
                model: [["ru", "Русский"], ["en", "English"], ["uk", "Українська"]]
                SettingButton {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData[1]
                    selected: Language.code === modelData[0]
                    onClicked: Language.select(modelData[0])
                }
            }
        }
    }

    Component {
        id: keyboardStep
        Pages.KeyboardPage {}
    }

    Component {
        id: themeStep

        ColumnLayout {
            Repeater {
                model: [["dark", "Тёмная"], ["light", "Светлая"], ["auto", "По времени"]]
                SettingButton {
                    required property var modelData
                    Layout.fillWidth: true
                    text: Language.text(modelData[1])
                    selected: Theme.mode === modelData[0]
                    onClicked: Theme.setMode(modelData[0])
                }
            }

            SettingButton {
                Layout.fillWidth: true
                text: Language.text("Цвет из обоев")
                selected: Theme.accentMode === "wallpaper"
                onClicked: Theme.setAccentMode(selected ? "default" : "wallpaper")
            }
        }
    }

    Component {
        id: wallpaperStep

        ColumnLayout {
            Image {
                Layout.fillWidth: true
                Layout.preferredHeight: 210
                visible: status === Image.Ready
                source: root.wallpaperPath ? "file://" + root.wallpaperPath.split("/").map(encodeURIComponent).join("/") : ""
                sourceSize.width: 960
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            SettingButton {
                text: Language.text("Выбрать изображение")
                onClicked: picker.open()
            }
        }
    }

    Component {
        id: widgetsStep

        ColumnLayout {
            Repeater {
                model: [["theme.amaterasu.desktopClock", "Часы", true], ["theme.amaterasu.desktopVitals", "Системные показатели", true], ["bar.dockEnabled", "Показывать док", false]]
                SettingButton {
                    required property var modelData
                    Layout.fillWidth: true
                    checkable: true
                    text: Language.text(modelData[1])
                    checked: Config.appearance.get(modelData[0], modelData[2])
                    selected: checked
                    onClicked: Config.appearance.set(modelData[0], checked)
                }
            }
        }
    }
    Component {
        id: defaultsStep
        Pages.DefaultsPage {
            slot: "browser"
        }
    }
}
