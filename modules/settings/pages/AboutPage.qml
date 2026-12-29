import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    signal openPage(string page)
    signal setupRequested()
    spacing: Theme.spacing.md

    readonly property string version: "v1.1 MARS"
    property var capabilities: null
    property var info: null
    property string error: ""

    Component.onCompleted: {
        job.start(["system"]);
        coreJob.start(["capabilities"]);
    }

    DesktopSettingsJob {
        id: coreJob
        script: ""
        onSucceeded: result => root.capabilities = result
    }

    DesktopSettingsJob {
        id: job
        onSucceeded: result => root.info = result
        onFailed: message => root.error = message
    }

    // Hero banner
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: hero.implicitHeight + 40
        radius: Theme.radius.xl
        color: Theme.accentContainer
        border.width: Theme.borderWidth
        border.color: Theme.accent

        ColumnLayout {
            id: hero
            anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: 20 }
            spacing: 4

            Text {
                text: "Visage Shell"
                color: Theme.onAccentContainer
                font.family: Theme.fontFamily
                font.pixelSize: 30
                font.weight: Font.DemiBold
            }

            Text {
                text: root.version + " · Amaterasu 天照"
                color: Theme.onAccentContainer
                opacity: 0.85
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSize.sm
            }
        }
    }

    // Quick actions row
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        SettingButton {
            Layout.fillWidth: true
            filled: true
            text: Language.text("Перезагрузить Quickshell")
            onClicked: Qt.callLater(() => Quickshell.reload(true))
        }

        SettingButton {
            Layout.fillWidth: true
            text: Language.text("Настройки Fastfetch")
            onClicked: root.openPage("fastfetch")
        }

        SettingButton {
            Layout.fillWidth: true
            text: Language.text("Пройти настройку заново")
            onClicked: root.setupRequested()
        }
    }

    // System specs grid
    GridLayout {
        Layout.fillWidth: true
        visible: !!root.info
        columns: width >= 540 ? 2 : 1
        columnSpacing: Theme.spacing.sm
        rowSpacing: Theme.spacing.sm

        Repeater {
            model: root.info ? [
                { name: Language.text("Устройство"), value: root.info.device },
                { name: Language.text("Операционная система"), value: root.info.os },
                { name: Language.text("Ядро и архитектура"), value: [root.info.kernel, root.info.architecture].filter(Boolean).join(" · ") },
                { name: Language.text("Процессор"), value: [root.info.cpu, root.info.threads ? root.info.threads + Language.text(" лог. потоков") : ""].filter(Boolean).join(" · ") },
                { name: Language.text("Графика"), value: (root.info.gpus || []).join("\n") },
                { name: Language.text("Доступная системе память"), value: root.info.memory ? root.info.memory + Language.text(" ГиБ") : "" },
                { name: Language.text("Композитор"), value: root.info.niri },
                { name: "Visage Core", value: root.capabilities?.version },
                { name: Language.text("Интерфейс"), value: root.info.quickshell || "Quickshell · Qt Quick" },
                { name: Language.text("Зависимости"), value: root.capabilities ? Object.keys(root.capabilities.tools)
                    .map(tool => tool + " " + (root.capabilities.tools[tool] ? "✓" : "—")).join(" · ") : "" }
            ] : []

            Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                implicitHeight: details.implicitHeight + 20
                radius: Theme.radius.md
                color: Theme.surfaceVariant
                border.width: Theme.borderWidth
                border.color: Theme.borderSubtle

                ColumnLayout {
                    id: details
                    anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
                    spacing: 3

                    Text {
                        text: modelData.name
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.xs
                    }

                    Text {
                        Layout.fillWidth: true
                        text: modelData.value || Language.text("Нет данных")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                }
            }
        }
    }

    SettingText {
        visible: text.length > 0
        text: root.error || (root.info ? "" : Language.text("Чтение сведений о системе…"))
        color: root.error ? Theme.error : Theme.textSecondary
    }
}
