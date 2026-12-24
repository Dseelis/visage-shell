import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property var tools: null
    Component.onCompleted: job.start(["capabilities"])

    DesktopSettingsJob {
        id: job
        script: ""
        onSucceeded: result => root.tools = result.tools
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

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: Language.text("Приватный режим")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Font.Medium
                    }

                    SettingText {
                        text: root.tools?.["wl-paste"] === false
                            ? Language.text("Требуется wl-clipboard.")
                            : Language.text("Не сохранять пароли и чувствительные данные в историю.")
                        color: root.tools?.["wl-paste"] === false ? Theme.warning : Theme.textSecondary
                        font.pixelSize: Theme.fontSize.xs
                    }
                }

                VisageSwitch {
                    checked: Config.appearance.get("clipboard.privateMode", true)
                    enabled: root.tools?.["wl-paste"] === true
                    Accessible.name: Language.text("Приватный режим")
                    onToggled: Config.appearance.set("clipboard.privateMode", checked)
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.borderSubtle
            }

            Repeater {
                model: [
                    { key: "limit", label: Language.text("Количество записей"), min: 1, max: 100, fallback: 30 },
                    { key: "days", label: Language.text("Срок хранения, дней"), min: 1, max: 90, fallback: 7 }
                ]

                RowLayout {
                    id: row
                    required property var modelData
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: row.modelData.label
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Font.Medium
                    }

                    VisageSpinBox {
                        from: row.modelData.min
                        to: row.modelData.max
                        editable: true
                        value: Config.appearance.get("clipboard." + row.modelData.key, row.modelData.fallback)
                        onValueModified: Config.appearance.set("clipboard." + row.modelData.key, value)
                    }
                }
            }
        }
    }
}
