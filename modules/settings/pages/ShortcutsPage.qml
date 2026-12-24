import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property var bindings: []
    property string error: ""
    readonly property var filteredBindings: root.bindings.filter(binding =>
        (binding.key + " " + binding.command).toLowerCase().includes(search.text.toLowerCase()))

    Component.onCompleted: job.start(["shortcuts"])

    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => { root.bindings = result; root.error = ""; }
        onFailed: message => root.error = message
    }

    // Card: Add / edit shortcut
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
                text: Language.text("Добавить")
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                VisageTextField {
                    id: keys
                    placeholderText: "Super+Shift+A"
                    Layout.preferredWidth: 160
                }

                VisageTextField {
                    id: cmd
                    placeholderText: Language.text("Команда")
                    Layout.fillWidth: true
                }

                SettingButton {
                    text: Language.text("Добавить")
                    filled: true
                    enabled: !job.running && !!keys.text.trim() && !!cmd.text.trim()
                    onClicked: {
                        job.start(["shortcuts", "add", keys.text.trim(), cmd.text]);
                        keys.clear();
                        cmd.clear();
                    }
                }
            }
        }
    }

    SettingText {
        text: root.error
        visible: !!text
        color: Theme.error
    }

    // Card: Shortcut list with keycap badges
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

            VisageTextField {
                id: search
                Layout.fillWidth: true
                placeholderText: Language.text("Поиск сочетаний")
            }

            SettingText {
                visible: root.filteredBindings.length === 0
                text: job.running ? Language.text("Загрузка…") : Language.text("Ничего не найдено")
            }

            Repeater {
                model: root.filteredBindings

                Rectangle {
                    id: row
                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: innerRow.implicitHeight + 14
                    radius: Theme.radius.md
                    color: Theme.surface
                    border.width: Theme.borderWidth
                    border.color: Theme.borderSubtle

                    RowLayout {
                        id: innerRow
                        anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 10 }
                        spacing: Theme.spacing.sm

                        Rectangle {
                            implicitWidth: keyText.implicitWidth + 14
                            implicitHeight: 26
                            radius: Theme.radius.sm
                            color: Theme.surfaceVariant
                            border.width: Theme.borderWidth
                            border.color: Theme.borderStrong

                            Text {
                                id: keyText
                                anchors.centerIn: parent
                                text: row.modelData.key
                                color: Theme.textPrimary
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize.xs
                                font.weight: Font.Medium
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.command
                            color: Theme.textSecondary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.xs
                            elide: Text.ElideRight
                        }

                        SettingButton {
                            visible: row.modelData.user
                            text: Language.text("Изменить")
                            onClicked: {
                                keys.text = row.modelData.key;
                                cmd.text = row.modelData.command;
                                cmd.forceActiveFocus();
                            }
                        }

                        SettingButton {
                            visible: row.modelData.user
                            text: Language.text("Удалить")
                            onClicked: job.start(["shortcuts", "remove", row.modelData.key])
                        }
                    }
                }
            }
        }
    }
}
