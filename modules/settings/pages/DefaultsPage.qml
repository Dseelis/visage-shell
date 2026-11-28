import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 12

    property string slot: "fileManager"
    property string pending: ""
    property var apps: []
    property var handlers: []
    property string message: ""
    readonly property string terminalId: {
        const id = Config.appearance.get("defaults.terminal", "Alacritty.desktop");
        return id.endsWith(".desktop") ? id : id + ".desktop";
    }

    function load() {
        pending = "";
        apps = [];
        handlers = [];
        message = "";
        job.start(["applications", slot]);
    }

    function choose(id) {
        if (slot === "terminal") {
            Config.appearance.set("defaults.terminal", id);
            Config.appearance.save();
            message = Language.text("Терминал сохранён");
        } else {
            pending = id;
            message = "";
            job.start(["applications", slot, id]);
        }
    }

    Component.onCompleted: load()

    DesktopSettingsJob {
        id: job
        onSucceeded: result => {
            root.apps = result.apps;
            root.handlers = result.defaults;
            if (root.pending)
                root.message = root.handlers.every(id => id === root.pending)
                    ? Language.text("Приложение сохранено") : Language.text("Система сохранила другой обработчик");
            root.pending = "";
        }
        onFailed: message => {
            root.pending = "";
            root.message = message;
        }
    }

    VisageComboBox {
        id: role
        Layout.fillWidth: true
        textRole: "label"
        valueRole: "id"
        enabled: !job.running
        model: [
            { id: "fileManager", label: Language.text("Файлы") },
            { id: "browser", label: Language.text("Браузер") },
            { id: "terminal", label: Language.text("Терминал") },
            { id: "editor", label: Language.text("Текстовый редактор") },
            { id: "player", label: Language.text("Медиаплеер") },
            { id: "images", label: Language.text("Просмотр изображений") },
            { id: "mime", label: Language.text("Другое MIME-соответствие") }
        ]
        onActivated: index => {
            root.slot = model[index].id;
            if (root.slot === "mime") {
                root.apps = [];
                root.handlers = [];
            } else {
                root.load();
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        visible: role.currentValue === "mime"
        VisageTextField { id: mime; Layout.fillWidth: true; placeholderText: "application/pdf" }
        SettingButton {
            text: Language.text("Обновить")
            enabled: !job.running && mime.text.includes("/")
            onClicked: { root.slot = "mime:" + mime.text.trim(); root.load(); }
        }
    }

    Text {
        Layout.fillWidth: true
        text: root.slot === "fileManager" ? Language.text("Папки · Win+E")
            : root.slot === "browser" ? Language.text("Ссылки HTTP и HTTPS, HTML-файлы · Win+B")
            : root.slot === "terminal" ? Language.text("Терминал Visage Shell · Win+T") : ""
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: 14
        wrapMode: Text.Wrap
    }

    Repeater {
        model: root.apps
        SettingButton {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 54
            cornerRadius: Theme.radius.md
            textAlignment: Text.AlignLeft
            selected: root.slot === "terminal" ? modelData.id === root.terminalId
                : root.handlers.length > 0 && root.handlers.every(id => id === modelData.id)
            text: (selected ? "✓  " : "") + modelData.name
            enabled: !job.running
            onClicked: root.choose(modelData.id)
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text.length > 0
        text: job.running ? Language.text("Загрузка…") : root.message || (root.apps.length === 0
            ? Language.text("Подходящие приложения не найдены") : root.slot === "browser"
                && root.handlers.length > 0 && !root.handlers.every(id => id === root.handlers[0])
                ? Language.text("Для ссылок и HTML выбраны разные обработчики") : "")
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: 14
        wrapMode: Text.Wrap
    }
}
