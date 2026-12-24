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

    property var entries: []
    property string error: ""
    readonly property var availableApps: DesktopEntries.applications.values.filter(app => !app.noDisplay)

    function iconFor(entry) {
        const rawId = String(entry?.id || "").replace(/\.desktop$/i, "");
        const byId = rawId ? DesktopEntries.byId(rawId) : null;
        if (byId?.icon) {
            const ic = String(byId.icon);
            return ic.startsWith("/") ? "file://" + ic : Quickshell.iconPath(ic, true);
        }
        const entryName = String(entry?.name || "").toLocaleLowerCase();
        const byName = availableApps.find(app => String(app.name || "").toLocaleLowerCase() === entryName);
        if (byName?.icon) {
            const ic = String(byName.icon);
            return ic.startsWith("/") ? "file://" + ic : Quickshell.iconPath(ic, true);
        }
        return Quickshell.iconPath("application-x-executable", true);
    }

    Component.onCompleted: job.start(["autostart"])

    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => { root.error = ""; root.entries = result; }
        onFailed: message => root.error = message
    }

    // Card: Add to autostart
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: addCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: addCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            Text {
                text: Language.text("Добавить приложение")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                VisageComboBox {
                    id: apps
                    Layout.fillWidth: true
                    model: root.availableApps
                    textRole: "name"
                }

                SettingButton {
                    text: Language.text("Добавить")
                    filled: true
                    enabled: !job.running && apps.currentIndex >= 0
                    onClicked: job.start(["autostart", "add-app", apps.model[apps.currentIndex].id])
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                VisageTextField {
                    id: title
                    Layout.fillWidth: true
                    placeholderText: Language.text("Название")
                }

                VisageTextField {
                    id: command
                    Layout.fillWidth: true
                    placeholderText: Language.text("Команда")
                }

                SettingButton {
                    text: Language.text("Добавить")
                    enabled: !job.running && !!title.text.trim() && !!command.text.trim()
                    onClicked: {
                        job.start(["autostart", "add", title.text, command.text]);
                        title.clear();
                        command.clear();
                    }
                }
            }
        }
    }

    SettingText {
        visible: !!root.error
        text: root.error
        color: Theme.error
    }

    // Card: Autostart entries with icons
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: listCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: listCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: Language.text("Автозапуск") + (root.entries.length > 0 ? " · " + root.entries.length : "")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Font.DemiBold
                }

                SettingButton {
                    text: Language.text("Обновить")
                    enabled: !job.running
                    onClicked: job.start(["autostart"])
                }
            }

            SettingText {
                visible: root.entries.length === 0
                text: job.running ? Language.text("Загрузка…") : Language.text("Ничего не найдено")
            }

            Repeater {
                model: root.entries

                Rectangle {
                    id: item
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: row.implicitHeight + 16
                    radius: Theme.radius.md
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.borderSubtle

                    RowLayout {
                        id: row
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.md

                        IconImage {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            source: root.iconFor(item.modelData)
                            smooth: true
                            opacity: item.modelData.enabled ? 1.0 : 0.45
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: item.modelData.name
                                color: item.modelData.enabled ? Theme.textPrimary : Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.sm
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: item.modelData.id
                                color: Theme.textTertiary
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize.xs
                                elide: Text.ElideRight
                            }
                        }

                        SettingButton {
                            text: Language.text("Удалить")
                            visible: item.modelData.user
                            enabled: !job.running
                            onClicked: job.start(["autostart", "remove", item.modelData.id])
                        }

                        VisageSwitch {
                            checked: !!item.modelData.enabled
                            enabled: !job.running
                            Accessible.name: item.modelData.name
                            onToggled: job.start(["autostart", "toggle", item.modelData.id])
                        }
                    }
                }
            }
        }
    }
}
