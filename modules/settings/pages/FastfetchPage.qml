import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property var downloadedLogos: []
    property var document: null
    property string version: ""
    property var inheritedModules: []
    property string output: ""
    property string message: ""
    property bool failed: false
    property bool dirty: false
    property bool opened: false
    property string action: "status"
    readonly property string amaterasuLogo: "$1  ┌──────┐\n$1  │ 天照 │\n$1  └──────┘"
    readonly property var choices: [
        {id: "auto", label: Language.text("Логотип системы")},
        {id: "small", label: Language.text("Маленький логотип")},
        {id: "amaterasu", label: "Amaterasu 天照"},
        {id: "none", label: Language.text("Без логотипа")},
        {id: "custom", label: Language.text("Из конфигурации")}
    ].concat(downloadedLogos)
    readonly property var modules: [
        {id: "os", label: Language.text("Операционная система")},
        {id: "host", label: Language.text("Устройство")},
        {id: "kernel", label: Language.text("Ядро")},
        {id: "uptime", label: Language.text("Время работы")},
        {id: "packages", label: Language.text("Пакеты")},
        {id: "wm", label: Language.text("Композитор")},
        {id: "shell", label: "Shell"},
        {id: "terminal", label: Language.text("Терминал")},
        {id: "display", label: Language.text("Экран")},
        {id: "cpu", label: "CPU"},
        {id: "gpu", label: "GPU"},
        {id: "memory", label: "RAM"},
        {id: "disk", label: Language.text("Диск")},
        {id: "battery", label: Language.text("Батарея")},
        {id: "colors", label: Language.text("Цвета")}
    ]
    readonly property var visibleModules: Array.isArray(document?.modules) ? document.modules : inheritedModules

    Component.onCompleted: {
        opened = true;
        request("status");
    }
    onVisibleChanged: {
        if (opened && visible && !dirty && !job.running)
            request("status");
    }

    function request(operation) {
        if (operation !== "status")
            commitColor();
        action = operation;
        failed = false;
        message = "";
        job.start(["fastfetch", operation, JSON.stringify(document), version]);
    }

    function setDocument(patch) {
        if (!document)
            return;
        document = Object.assign({}, document, patch);
        dirty = true;
    }

    function logoIndex() {
        const logo = document?.logo;
        const downloaded = downloadedLogos.findIndex(item => JSON.stringify(item.logo) === JSON.stringify(logo));
        if (downloaded >= 0) return 5 + downloaded;
        if (typeof logo === "string")
            return logo === "none" ? 3 : logo === "auto" ? 0 : 4;
        if (logo?.source === amaterasuLogo && logo.type === "data")
            return 2;
        if (!logo || (!logo.source && (!logo.type || logo.type === "auto")))
            return 0;
        if (logo.type === "small" && !logo.source)
            return 1;
        if (logo.type === "none")
            return 3;
        return 4;
    }

    function chooseLogo(index) {
        const choice = choices[index];
        if (choice.logo !== undefined) {
            setDocument({logo: choice.logo});
            return;
        }
        const id = choice.id;
        if (id === "custom")
            return;
        const logo = id === "amaterasu" ? {type: "data", source: amaterasuLogo, color: {"1": "#E49A82"}, padding: {right: 3}}
            : {type: id};
        if (id === "amaterasu") {
            const display = document.display ?? {};
            setDocument({logo: logo, display: Object.assign({}, display, {color: Object.assign({}, colorOptions(), {keys: "#E49A82"})})});
            return;
        }
        setDocument({logo: logo});
    }

    function colorOptions() {
        const color = document?.display?.color;
        return typeof color === "string" ? {keys: color, title: color} : (color ?? {});
    }

    function commitColor() {
        const value = colorField.text.trim();
        if (!document || value === (colorOptions().keys ?? ""))
            return;
        const display = document?.display ?? {};
        const color = Object.assign({}, colorOptions());
        if (value)
            color.keys = value;
        else
            delete color.keys;
        setDocument({display: Object.assign({}, display, {color: color})});
    }

    function kind(module) {
        return String(typeof module === "string" ? module : module?.type ?? "").toLowerCase();
    }

    function setModule(id, checked) {
        const remaining = visibleModules.filter(module => kind(module) !== id);
        if (checked) {
            const trailing = remaining.findIndex(module => ["break", "colors"].includes(kind(module)));
            remaining.splice(trailing < 0 || id === "colors" ? remaining.length : trailing, 0, id);
        }
        setDocument({modules: remaining});
    }

    DesktopSettingsJob {
        id: job
        script: "fastfetch-settings.py"
        onSucceeded: result => {
            if (root.action === "status") {
                root.document = result.document;
                root.version = result.version;
                root.inheritedModules = result.inheritedModules;
                root.downloadedLogos = result.logos ?? [];
                root.dirty = false;
                root.output = "";
            } else {
                root.output = result.preview;
                if (root.action === "save") {
                    root.version = result.version;
                    root.dirty = false;
                    root.message = Language.text("Настройки сохранены");
                }
            }
        }
        onFailed: message => {
            root.failed = true;
            root.message = message;
        }
    }

    // Card: Logo & key color
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: appearanceCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: appearanceCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                SettingText {
                    text: Language.text("Логотип")
                    color: Theme.textPrimary
                    Layout.fillWidth: false
                    Layout.preferredWidth: 130
                }

                VisageComboBox {
                    Layout.fillWidth: true
                    Accessible.name: Language.text("Логотип")
                    enabled: !!root.document && !job.running
                    model: root.choices
                    textRole: "label"
                    currentIndex: root.logoIndex()
                    onActivated: index => {
                        root.chooseLogo(index);
                        currentIndex = Qt.binding(() => root.logoIndex());
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                SettingText {
                    text: Language.text("Цвет подписей")
                    color: Theme.textPrimary
                    Layout.fillWidth: false
                    Layout.preferredWidth: 130
                }

                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    radius: 12
                    color: /^#[0-9a-fA-F]{6}$/.test(colorField.text.trim()) ? colorField.text.trim() : Theme.accent
                    border.width: Theme.borderWidth
                    border.color: Theme.borderStrong
                }

                VisageTextField {
                    id: colorField
                    Layout.fillWidth: true
                    enabled: !!root.document && !job.running
                    Accessible.name: Language.text("Цвет подписей")
                    placeholderText: "#E49A82"
                    text: root.colorOptions().keys ?? ""
                    onEditingFinished: {
                        root.commitColor();
                        text = Qt.binding(() => root.colorOptions().keys ?? "");
                    }
                }
            }
        }
    }

    // Card: Fastfetch modules grid
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: modsCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: modsCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Модули Fastfetch")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            GridLayout {
                Layout.fillWidth: true
                columns: width > 560 ? 3 : 2
                columnSpacing: Theme.spacing.md
                rowSpacing: Theme.spacing.xs

                Repeater {
                    model: root.modules
                    VisageSwitch {
                        required property var modelData
                        text: modelData.label
                        enabled: !!root.document && !job.running
                        checked: root.visibleModules.some(module => root.kind(module) === modelData.id)
                        onToggled: root.setModule(modelData.id, checked)
                    }
                }
            }
        }
    }

    // Actions row
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        SettingButton {
            text: Language.text("Предпросмотр")
            enabled: !!root.document && !job.running
            onClicked: root.request("preview")
        }

        SettingButton {
            text: Language.text("Сохранить")
            filled: true
            enabled: !!root.document && (root.dirty || !root.version || colorField.text.trim() !== (root.colorOptions().keys ?? "")) && !job.running
            onClicked: root.request("save")
        }

        SettingButton {
            text: Language.text("Обновить")
            enabled: !job.running
            onClicked: root.request("status")
        }

        Item { Layout.fillWidth: true }

        SettingText {
            visible: text !== ""
            Layout.fillWidth: false
            text: job.running ? Language.text("Загрузка…") : root.message
            color: root.failed ? Theme.error : Theme.textSecondary
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: outputText.implicitHeight + 24
        visible: !!root.output
        radius: Theme.radius.md
        color: Theme.background
        border.color: Theme.border
        clip: true

        Text {
            id: outputText
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            text: root.output
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: Theme.textPrimary
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSize.sm
        }
    }
}
