import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.services
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    readonly property var apps: [...new Set(NotificationCenter.history.map(item => item.app).filter(Boolean))]
    readonly property var filteredHistory: NotificationCenter.history.filter(
        item => appFilter.currentIndex <= 0 || item.app === appFilter.currentText)

    // Card: General notification behavior
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: generalCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: generalCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: Language.text("Не беспокоить")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Font.Medium
                    }
                    SettingText {
                        text: Language.text("Отключить всплывающие уведомления.")
                        font.pixelSize: Theme.fontSize.xs
                    }
                }

                VisageSwitch {
                    checked: NotificationCenter.manualDnd
                    Accessible.name: Language.text("Не беспокоить")
                    onToggled: Config.appearance.set("notifications.dnd", checked)
                }
            }

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: Language.text("Не беспокоить, когда игра в фокусе")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Font.Medium
                    }
                    SettingText {
                        visible: NotificationCenter.gameDnd
                        text: Language.text("Режим «Не беспокоить» включён для игры.")
                        color: Theme.accent
                        font.pixelSize: Theme.fontSize.xs
                    }
                }

                VisageSwitch {
                    checked: Config.appearance.get("notifications.dndInGames", true)
                    Accessible.name: Language.text("Не беспокоить, когда игра в фокусе")
                    onToggled: Config.appearance.set("notifications.dndInGames", checked)
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            RowLayout {
                Layout.fillWidth: true

                SettingText {
                    text: Language.text("Время показа, секунд")
                    color: Theme.textPrimary
                }

                VisageSpinBox {
                    from: 1; to: 30
                    value: Config.appearance.get("notifications.timeout", 5)
                    onValueModified: Config.appearance.set("notifications.timeout", value)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                SettingText {
                    text: Language.text("Положение уведомлений")
                    color: Theme.textPrimary
                }

                SettingButton {
                    text: Language.text("Слева")
                    selected: Config.appearance.get("notifications.position", "right") === "left"
                    onClicked: Config.appearance.set("notifications.position", "left")
                }

                SettingButton {
                    text: Language.text("Справа")
                    selected: Config.appearance.get("notifications.position", "right") !== "left"
                    onClicked: Config.appearance.set("notifications.position", "right")
                }
            }
        }
    }

    // Card: Notification sound
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: soundCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        RowLayout {
            id: soundCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: Language.text("Звук уведомлений")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    font.weight: Font.Medium
                }
                SettingText {
                    text: Language.text("Воспроизводить выбранный звук при новом уведомлении.")
                    font.pixelSize: Theme.fontSize.xs
                }
            }

            VisageSwitch {
                checked: Config.appearance.get("notifications.sound", false)
                Accessible.name: Language.text("Звук уведомлений")
                onToggled: Config.appearance.set("notifications.sound", checked)
            }
        }
    }

    // Card: History & per-app mute
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: historyCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: historyCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.sm

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                Text {
                    Layout.fillWidth: true
                    text: Language.text("История") + (NotificationCenter.history.length > 0 ? " · " + NotificationCenter.history.length : "")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Font.DemiBold
                }

                SettingButton {
                    visible: NotificationCenter.history.length > 0
                    text: Language.text("Очистить историю")
                    onClicked: NotificationCenter.history = []
                }
            }

            VisageComboBox {
                id: appFilter
                visible: root.apps.length > 1
                Layout.fillWidth: true
                model: [Language.text("Все приложения")].concat(root.apps)
            }

            SettingText {
                visible: root.filteredHistory.length === 0
                text: Language.text("История уведомлений пуста.")
            }

            Repeater {
                model: root.filteredHistory

                Rectangle {
                    id: entry
                    required property var modelData
                    readonly property bool muted: NotificationCenter.mutedApps.includes(entry.modelData.app)

                    Layout.fillWidth: true
                    implicitHeight: entryRow.implicitHeight + 16
                    radius: Theme.radius.md
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.borderSubtle

                    RowLayout {
                        id: entryRow
                        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.sm

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                visible: !!entry.modelData.app
                                text: entry.modelData.app + (entry.muted ? " · " + Language.text("заглушено") : "")
                                color: entry.muted ? Theme.textTertiary : Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.xs
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: !!entry.modelData.title
                                text: entry.modelData.title
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.sm
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            SettingText {
                                visible: !!entry.modelData.body
                                text: entry.modelData.body
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                font.pixelSize: Theme.fontSize.xs
                            }
                        }

                        SettingButton {
                            text: entry.muted ? Language.text("Включить") : Language.text("Заглушить")
                            visible: !!entry.modelData.app
                            onClicked: Config.appearance.set("notifications.mutedApps", entry.muted
                                ? NotificationCenter.mutedApps.filter(app => app !== entry.modelData.app)
                                : NotificationCenter.mutedApps.concat(entry.modelData.app))
                        }
                    }
                }
            }
        }
    }
}
