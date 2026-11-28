import QtQuick
import qs.core.config
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.compositor
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 12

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

    Text {
        text: Language.text("Подсветка клавиатуры")
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: 16
    }

    RowLayout {
        visible: root.lightLevel >= 0
        Repeater {
            model: root.lightMaximum + 1
            SettingButton {
                required property int index
                text: index === 0 ? Language.text("Выключена") : String(index)
                selected: root.lightLevel === index
                enabled: !light.running
                onClicked: light.start(["keyboard-light", String(index)])
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: !!root.lightError || (!light.running && root.lightLevel < 0)
        text: root.lightError || Language.text("Подсветка клавиатуры недоступна.")
        color: Theme.textSecondary
        wrapMode: Text.Wrap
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

    Text {
        Layout.fillWidth: true
        text: Language.text("Активная раскладка · ") + (Compositor.keyboardLayouts[Compositor.keyboardLayoutIndex] || Language.text("недоступна"))
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: 16
        wrapMode: Text.Wrap
    }

    SettingButton {
        text: Language.text("Следующая раскладка") + (root.shortcut === "Alt+Shift" && !root.hasOverride ? "" : " · " + root.shortcut)
        selected: true
        enabled: Compositor.status === "connected" && Compositor.keyboardLayouts.length > 1
        onClicked: Compositor.switchKeyboardLayout()
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: Language.text("Сочетание для переключения")
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: 14
            wrapMode: Text.Wrap
        }

        VisageComboBox {
            model: root.shortcuts
            currentIndex: root.shortcuts.indexOf(root.shortcut)
            enabled: !job.running && count > 0
            Accessible.name: Language.text("Сочетание для переключения раскладки")
            palette.base: Theme.surface
            palette.button: Theme.surfaceVariant
            palette.buttonText: Theme.textPrimary
            palette.text: Theme.textPrimary
            palette.highlight: Theme.accentContainer
            palette.highlightedText: Theme.textPrimary
            onActivated: index => {
                const choice = root.shortcuts[index];
                currentIndex = Qt.binding(() => root.shortcuts.indexOf(root.shortcut));
                if (choice !== root.shortcut)
                    root.apply("shortcut", ["--shortcut", choice]);
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: root.selected.length === 1 ? Language.text("Для переключения добавьте ещё одну раскладку")
            : root.selected.length > 1 ? Language.text("Раскладки в порядке переключения")
            : (root.shortcut === "Alt+Shift"
                ? Language.text("Чтобы включить Alt+Shift, добавьте от двух до четырёх раскладок.")
                : Language.text("Niri использует системные раскладки. Для собственного списка добавьте от двух до четырёх раскладок."))
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: 14
        wrapMode: Text.Wrap
    }

    Repeater {
        model: root.selected
        RowLayout {
            id: layoutRow
            required property string modelData
            required property int index
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: layoutRow.index + 1 + ".  " + root.label(layoutRow.modelData)
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 14
                wrapMode: Text.Wrap
            }
            SettingButton {
                text: Language.text("Удалить")
                enabled: !job.running
                onClicked: root.selected = root.selected.filter(id => id !== layoutRow.modelData)
            }
        }
    }

    VisageTextField {
        id: search
        Layout.fillWidth: true
        placeholderText: Language.text("Поиск раскладки или варианта")
        color: Theme.textPrimary
        placeholderTextColor: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: 14
        padding: 12
        background: Rectangle {
            color: Theme.surface
            radius: Theme.radius.md
            border.color: search.activeFocus ? Theme.focusRing : Theme.border
        }
    }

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
        palette.base: Theme.surface
        palette.window: Theme.surface
        palette.button: Theme.surfaceVariant
        palette.buttonText: Theme.textPrimary
        palette.text: Theme.textPrimary
        palette.highlight: Theme.accentContainer
        palette.highlightedText: Theme.textPrimary
    }

    RowLayout {
        Layout.fillWidth: true
        SettingButton {
            text: Language.text("Добавить")
            enabled: picker.enabled && picker.currentIndex >= 0
            onClicked: root.selected = root.selected.concat(picker.currentValue)
        }
        Item { Layout.fillWidth: true }
        SettingButton {
            text: Language.text("Системные")
            visible: root.hasOverride
            enabled: !job.running
            Accessible.description: Language.text("Вернуть раскладки из системной конфигурации Niri")
            onClicked: root.apply("layouts", ["--system"])
        }
        SettingButton {
            text: Language.text("Применить")
            filled: true
            enabled: !job.running && root.selected.length >= 2
            onClicked: root.apply("layouts", root.selected)
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text.length > 0
        text: job.running ? Language.text("Загрузка…") : root.message
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: 14
        wrapMode: Text.Wrap
    }
}
