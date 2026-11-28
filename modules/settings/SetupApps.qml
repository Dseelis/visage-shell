import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core.config
import qs.core.theme
import "ui"

ColumnLayout {
    id: root

    property var catalog: null
    property var selected: []
    property string profile: ""
    property bool reviewing: false
    property string status: ""
    property string output: ""
    property string error: ""
    property bool receivedResult: false
    readonly property alias installing: installer.running
    readonly property var pending: (catalog?.apps ?? []).filter(app => selected.includes(app.id) && app.source && !app.installed)
    readonly property string script: Quickshell.shellPath("tools/setup-apps.py")

    spacing: 12

    function localized(entry) {
        return entry[Language.code] || entry.en;
    }

    function application(id) {
        return catalog.apps.find(app => app.id === id);
    }

    function selectProfile(persona) {
        profile = persona.id;
        const ids = persona.apps ?? catalog.groups
            .filter(group => persona.groups.includes(group.id))
            .reduce((apps, group) => apps.concat(group.apps), []);
        selected = ids.filter((id, index) => {
            if (ids.indexOf(id) !== index)
                return false;
            const app = application(id);
            return app?.source && !app.installed;
        });
    }

    function changeSelection(id, checked) {
        profile = "";
        selected = checked ? selected.concat(id) : selected.filter(choice => choice !== id);
    }

    function install() {
        status = Language.text("Подготовка установки…");
        error = "";
        output = "";
        receivedResult = false;
        reviewing = false;
        installer.command = ["/usr/bin/python3", script, "install"].concat(pending.map(app => app.id));
        installer.running = true;
    }

    Process {
        id: loader
        command: ["/usr/bin/python3", root.script, "catalog"]
        running: true
        stdout: StdioCollector {
            id: data
        }
        stderr: StdioCollector {
            id: catalogError
        }
        onExited: code => {
            try {
                if (code !== 0)
                    throw new Error(catalogError.text.trim());
                root.catalog = JSON.parse(data.text);
                root.error = "";
            } catch (failure) {
                root.error = Language.text("Не удалось загрузить каталог программ.") + " " + failure.message;
            }
        }
    }

    Process {
        id: installer
        stderr: StdioCollector {
            id: installError
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const event = JSON.parse(line);
                    if (event.event === "phase")
                        root.status = Language.text("Установка") + " · " + event.source;
                    else if (event.event === "output")
                        root.output = (root.output + event.text + "\n").slice(-3500);
                    else if (event.event === "done") {
                        root.receivedResult = true;
                        root.catalog = event.catalog;
                        root.selected = event.failed;
                        root.status = event.failed.length === 0 ? Language.text("Выбранные программы установлены.") : Language.text("Не удалось установить") + " · " + event.failed.map(id => root.localized(root.application(id))).join(", ");
                    }
                } catch (failure) {
                    root.output = (root.output + line + "\n").slice(-3500);
                }
            }
        }
        onExited: code => {
            if (!root.receivedResult) {
                root.status = "";
                root.error = Language.text("Не удалось запустить установку.") + " " + installError.text.trim();
            }
        }
    }

    SettingText {
        visible: loader.running || !!root.error
        text: loader.running ? Language.text("Загрузка…") : root.error
        color: loader.running ? Theme.textSecondary : Theme.error
    }
    SettingButton {
        visible: !loader.running && !root.catalog
        text: Language.text("Повторить")
        onClicked: loader.running = true
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8
        visible: !root.reviewing && !root.installing

        Repeater {
            model: root.catalog?.personas ?? []
            SettingButton {
                required property var modelData
                text: root.localized(modelData)
                selected: root.profile === modelData.id
                onClicked: root.selectProfile(modelData)
            }
        }
        SettingButton {
            visible: root.selected.length > 0
            text: Language.text("Снять выбор")
            onClicked: {
                root.profile = "";
                root.selected = [];
            }
        }
    }

    SettingText {
        visible: !!root.status
        text: root.status
        color: Theme.textPrimary
    }
    ProgressBar {
        visible: root.installing
        Layout.fillWidth: true
        indeterminate: root.installing
    }
    SettingText {
        visible: !!root.output
        text: root.output.trim().split("\n").slice(-8).join("\n")
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize.sm
    }

    SettingButton {
        visible: root.pending.length > 0 && !root.reviewing && !root.installing
        text: Language.text("Проверить список установки") + " · " + root.pending.length
        filled: true
        onClicked: root.reviewing = true
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.reviewing

        SettingText {
            text: root.pending.map(app => root.localized(app) + " · " + app.source).join("\n")
        }
        SettingText {
            visible: root.pending.some(app => app.source === "pacman")
            text: Language.text("Pacman обновит систему вместе с установкой программ и может запросить пароль администратора.")
        }
        RowLayout {
            SettingButton {
                text: Language.text("Изменить выбор")
                onClicked: root.reviewing = false
            }
            SettingButton {
                text: Language.text("Установить выбранное")
                filled: true
                onClicked: root.install()
            }
        }
    }

    Repeater {
        model: root.reviewing || root.installing ? [] : root.catalog?.groups ?? []
        ColumnLayout {
            id: group
            required property var modelData
            Layout.fillWidth: true

            SettingText {
                text: root.localized(group.modelData)
                color: Theme.textPrimary
                font.weight: Font.DemiBold
            }
            Repeater {
                model: group.modelData.apps
                SettingButton {
                    required property string modelData
                    readonly property var app: root.application(modelData)
                    Layout.fillWidth: true
                    enabled: !!app.source && !app.installed
                    checkable: true
                    checked: app.installed || root.selected.includes(modelData)
                    selected: checked
                    textAlignment: Text.AlignLeft
                    text: root.localized(app) + " · " + (app.installed ? Language.text("Установлено") : app.source || Language.text("Источник недоступен"))
                    onClicked: root.changeSelection(modelData, checked)
                }
            }
        }
    }
}
