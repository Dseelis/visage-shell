import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.compositor
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property var catalog: []
    property var selected: []
    property bool hasOverride: false
    property string shortcut: "Alt+Shift"
    property var shortcuts: []
    property string operation: ""
    property int lightLevel: -1
    property int lightMaximum: 0
    property string lightError: ""
    property string message: ""

    function label(id) {
        return catalog.find(item => item.id === id)?.name || id;
    }

    function apply(operation, args) {
        root.operation = operation;
        message = "";
        job.start(["keyboard"].concat(args));
    }

    Component.onCompleted: {
        job.start(["keyboard"]);
        light.start(["keyboard-light"]);
    }

    DesktopSettingsJob {
        id: light
        script: "power-display.py"
        onSucceeded: result => {
            root.lightLevel = result.level ?? -1;
            root.lightMaximum = result.maximum ?? 0;
            root.lightError = "";
        }
        onFailed: message => root.lightError = message
    }

    DesktopSettingsJob {
        id: job
        onSucceeded: result => {
            root.catalog = result.catalog;
            root.shortcuts = result.shortcuts;
            root.shortcut = result.shortcut;
            if (root.operation !== "shortcut") {
                root.selected = result.selected;
                root.hasOverride = result.selected.length > 0;
            }
            if (root.operation)
                root.message = root.operation === "shortcut"
                    ? Language.text("Сочетание сохранено") : Language.text("Раскладки сохранены");
            root.operation = "";
        }
        onFailed: message => {
            root.message = message;
            root.operation = "";
        }
    }

    // Card: Keyboard backlight
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: lightCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: lightCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Подсветка клавиатуры")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                visible: root.lightLevel >= 0
                spacing: Theme.spacing.sm

                Repeater {
                    model: root.lightMaximum + 1
                    SettingButton {
                        required property int index
                        Layout.fillWidth: true
                        text: index === 0 ? Language.text("Выключена") : String(index)
                        selected: root.lightLevel === index
                        enabled: !light.running
                        onClicked: light.start(["keyboard-light", String(index)])
                    }
                }
            }

            SettingText {
                visible: !!root.lightError || (!light.running && root.lightLevel < 0)
                text: root.lightError || Language.text("Подсветка клавиатуры недоступна.")
                font.pixelSize: Theme.fontSize.xs
            }
        }
    }

    // Card: Keyboard layouts
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: layoutsCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: layoutsCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: Language.text("Активная раскладка · ") + (Compositor.keyboardLayouts[Compositor.keyboardLayoutIndex] || Language.text("недоступна"))
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.md
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    SettingText {
                        text: root.selected.length === 1 ? Language.text("Для переключения добавьте ещё одну раскладку")
                            : root.selected.length > 1 ? Language.text("Раскладки в порядке переключения")
                            : (root.shortcut === "Alt+Shift"
                                ? Language.text("Чтобы включить Alt+Shift, добавьте от двух до четырёх раскладок.")
                                : Language.text("Niri использует системные раскладки. Для собственного списка добавьте от двух до четырёх раскладок."))
                        font.pixelSize: Theme.fontSize.xs
                    }
                }

                SettingButton {
                    text: Language.text("Следующая раскладка")
                    filled: true
                    enabled: Compositor.status === "connected" && Compositor.keyboardLayouts.length > 1
                    onClicked: Compositor.switchKeyboardLayout()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                SettingText {
                    text: Language.text("Сочетание для переключения")
                    color: Theme.textPrimary
                }

                VisageComboBox {
                    model: root.shortcuts
                    currentIndex: root.shortcuts.indexOf(root.shortcut)
                    enabled: !job.running && count > 0
                    Accessible.name: Language.text("Сочетание для переключения раскладки")
                    onActivated: index => {
                        const choice = root.shortcuts[index];
                        currentIndex = Qt.binding(() => root.shortcuts.indexOf(root.shortcut));
                        if (choice !== root.shortcut)
                            root.apply("shortcut", ["--shortcut", choice]);
                    }
                }
            }

            Repeater {
                model: root.selected

                Rectangle {
                    id: layoutRow
                    required property string modelData
                    required property int index

                    Layout.fillWidth: true
                    implicitHeight: innerLayout.implicitHeight + 14
                    radius: Theme.radius.md
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.borderSubtle

                    RowLayout {
                        id: innerLayout
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.sm

                        Text {
                            text: (layoutRow.index + 1) + "."
                            color: Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.sm
                            font.weight: Font.Bold
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.label(layoutRow.modelData)
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.sm
                            elide: Text.ElideRight
                        }

                        SettingButton {
                            text: Language.text("Удалить")
                            enabled: !job.running
                            onClicked: root.selected = root.selected.filter(id => id !== layoutRow.modelData)
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            VisageTextField {
                id: search
                Layout.fillWidth: true
                placeholderText: Language.text("Поиск раскладки или варианта")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                VisageComboBox {
                    id: picker
                    Layout.fillWidth: true
                    enabled: !job.running && root.selected.length < 4 && count > 0
                    textRole: "name"
                    valueRole: "id"
                    model: {
                        const query = search.text.trim().toLowerCase();
                        return root.catalog.filter(item => !root.selected.includes(item.id)
                            && (item.id.includes(query) || item.name.toLowerCase().includes(query)));
                    }
                }

                SettingButton {
                    text: Language.text("Добавить")
                    enabled: picker.enabled && picker.currentIndex >= 0
                    onClicked: root.selected = root.selected.concat(picker.currentValue)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                SettingButton {
                    text: Language.text("Применить")
                    filled: true
                    enabled: !job.running && root.selected.length >= 2
                    onClicked: root.apply("layouts", root.selected)
                }

                SettingButton {
                    text: Language.text("Системные")
                    visible: root.hasOverride
                    enabled: !job.running
                    Accessible.description: Language.text("Вернуть раскладки из системной конфигурации Niri")
                    onClicked: root.apply("layouts", ["--system"])
                }

                SettingText {
                    visible: text.length > 0
                    text: job.running ? Language.text("Загрузка…") : root.message
                    font.pixelSize: Theme.fontSize.xs
                }
            }
        }
    }
}
