import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property string slot: "fileManager"
    property string pending: ""
    property var apps: []
    property var handlers: []
    property string message: ""
    readonly property string terminalId: {
        const id = Config.appearance.get("defaults.terminal", "Alacritty.desktop");
        return id.endsWith(".desktop") ? id : id + ".desktop";
    }

    function iconForId(desktopId) {
        const clean = String(desktopId || "").replace(/\.desktop$/i, "");
        const entry = clean ? DesktopEntries.byId(clean) : null;
        if (entry?.icon) {
            const ic = String(entry.icon);
            return ic.startsWith("/") ? "file://" + ic : Quickshell.iconPath(ic, true);
        }
        return Quickshell.iconPath("application-x-executable", true);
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

    // Card: Category selector
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: pickerCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: pickerCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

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
                spacing: Theme.spacing.sm

                VisageTextField {
                    id: mime
                    Layout.fillWidth: true
                    placeholderText: "application/pdf"
                }

                SettingButton {
                    text: Language.text("Обновить")
                    filled: true
                    enabled: !job.running && mime.text.includes("/")
                    onClicked: { root.slot = "mime:" + mime.text.trim(); root.load(); }
                }
            }

            SettingText {
                visible: !!text
                text: root.slot === "fileManager" ? Language.text("Папки · Win+E")
                    : root.slot === "browser" ? Language.text("Ссылки HTTP и HTTPS, HTML-файлы · Win+B")
                    : root.slot === "terminal" ? Language.text("Терминал Visage Shell · Win+T") : ""
                font.pixelSize: Theme.fontSize.xs
            }
        }
    }

    // Card: Applications list with icons
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: appsCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: appsCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            Repeater {
                model: root.apps

                Rectangle {
                    id: appCard
                    required property var modelData
                    readonly property bool chosen: root.slot === "terminal"
                        ? modelData.id === root.terminalId
                        : root.handlers.length > 0 && root.handlers.every(id => id === modelData.id)

                    Layout.fillWidth: true
                    implicitHeight: appRow.implicitHeight + 16
                    radius: Theme.radius.md
                    color: appCard.chosen ? Theme.accentContainer : appArea.containsMouse ? Theme.interactiveHover : Theme.surface
                    border.width: Theme.borderWidth
                    border.color: appCard.chosen ? Theme.accent : Theme.borderSubtle

                    RowLayout {
                        id: appRow
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.md

                        IconImage {
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            source: root.iconForId(appCard.modelData.id)
                            smooth: true
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: appCard.modelData.name
                                color: appCard.chosen ? Theme.onAccentContainer : Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.sm
                                font.weight: appCard.chosen ? Font.DemiBold : Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: appCard.modelData.id
                                color: appCard.chosen ? Theme.onAccentContainer : Theme.textTertiary
                                opacity: appCard.chosen ? 0.8 : 1
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize.xs
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            visible: appCard.chosen
                            text: "✓"
                            color: Theme.onAccentContainer
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.lg
                            font.weight: Font.Bold
                        }
                    }

                    MouseArea {
                        id: appArea
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !job.running
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.choose(appCard.modelData.id)
                    }
                }
            }

            SettingText {
                visible: text.length > 0
                text: job.running ? Language.text("Загрузка…") : root.message || (root.apps.length === 0
                    ? Language.text("Подходящие приложения не найдены") : root.slot === "browser"
                        && root.handlers.length > 0 && !root.handlers.every(id => id === root.handlers[0])
                        ? Language.text("Для ссылок и HTML выбраны разные обработчики") : "")
                font.pixelSize: Theme.fontSize.xs
            }
        }
    }
}
