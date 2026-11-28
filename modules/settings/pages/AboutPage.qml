import QtQuick
import qs.core.config
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import "../ui"
import qs.core.theme
import qs.core.utils

ColumnLayout {
    id: root
    signal openPage(string page)
    signal setupRequested()
    spacing: 16

    readonly property string version: "v0.1rc"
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

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: hero.implicitHeight + 48
        radius: Theme.radius.xl
        color: Theme.accentContainer

        ColumnLayout {
            id: hero
            anchors.fill: parent
            anchors.margins: 24
            spacing: 5

            Text {
                text: "Visage Shell"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 34
                font.weight: Font.DemiBold
            }
            Text {
                text: root.version
                color: Theme.textPrimary
                font.family: Theme.fontMono
                font.pixelSize: 14
            }
        }
    }


    RowLayout {
        SettingButton {
            text: Language.text("Перезагрузить Quickshell")
            onClicked: Qt.callLater(() => Quickshell.reload(true))
        }
        SettingButton {
            text: Language.text("Настройки Fastfetch")
            onClicked: root.openPage("fastfetch")
        }
    }

    SettingButton {
        text: Language.text("Пройти настройку заново")
        onClicked: root.setupRequested()
    }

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
            { name: Language.text("Зависимости"), value: root.capabilities ? Object.keys(root.capabilities.tools)
                .map(tool => tool + " " + (root.capabilities.tools[tool] ? "✓" : "—")).join(" · ") : "" },
            { name: Language.text("Интерфейс"), value: root.info.quickshell || "Quickshell · Qt Quick" }
        ] : []

        Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: details.implicitHeight + 24
            radius: Theme.radius.lg
            color: Theme.surfaceElevated

            ColumnLayout {
                id: details
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4

                Text {
                    text: modelData.name
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }
                Text {
                    Layout.fillWidth: true
                    text: modelData.value || Language.text("Нет данных")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text.length > 0
        text: root.error || (root.info ? "" : Language.text("Чтение сведений о системе…"))
        color: Theme.textSecondary
        wrapMode: Text.Wrap
    }
}
