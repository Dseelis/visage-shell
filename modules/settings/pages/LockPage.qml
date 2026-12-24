import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property var options: ({})
    Component.onCompleted: job.start(["capabilities"])

    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => root.options = result.tools
    }

    Rectangle {
        Layout.fillWidth: true
        visible: root.options.swaylock !== true
        implicitHeight: warnText.implicitHeight + Theme.spacing.md * 2
        radius: Theme.radius.md
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.warning

        SettingText {
            id: warnText
            anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: Theme.spacing.md }
            text: Language.text("Для блокировки экрана требуется swaylock.")
            color: Theme.warning
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: cardCol.implicitHeight + Theme.spacing.lg * 2
        radius: Theme.radius.lg
        color: Theme.surfaceVariant
        border.width: Theme.borderWidth
        border.color: Theme.borderSubtle

        ColumnLayout {
            id: cardCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
            spacing: Theme.spacing.md

            Repeater {
                model: [
                    { key: "lock", label: Language.text("Блокировка экрана"), enabled: root.options.swaylock === true },
                    { key: "displayOff", label: Language.text("Выключение экрана"), enabled: true },
                    { key: "suspend", label: Language.text("Автоматический сон"), enabled: true }
                ]

                RowLayout {
                    id: row
                    required property var modelData
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.label
                        color: row.modelData.enabled ? Theme.textPrimary : Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Font.Medium
                    }

                    VisageSpinBox {
                        from: 0
                        to: 180
                        enabled: row.modelData.enabled
                        editable: true
                        value: Config.appearance.get("idle." + row.modelData.key, 0)
                        onValueModified: Config.appearance.set("idle." + row.modelData.key, value)
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            SettingText {
                text: Language.text("Время в минутах. Ноль отключает действие.")
                font.pixelSize: Theme.fontSize.xs
            }
        }
    }
}
