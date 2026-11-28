import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.core.config
import qs.core.theme
import qs.core.utils
import "../ui"

ColumnLayout {
    id: root
    spacing: 12

    property var state: null
    property string error: ""
    readonly property bool busy: job.running || installer.running

    Component.onCompleted: job.start(["cursor-theme"])

    RowLayout {
        Layout.fillWidth: true
        SettingText {
            Layout.fillWidth: true
            text: Language.text("Размер курсора, px")
        }
        VisageSpinBox {
            id: cursorSize
            from: 8
            to: 128
            editable: true
            value: 24
            enabled: !!root.state && !root.busy
            Accessible.name: Language.text("Размер курсора, px")
        }
        SettingButton {
            text: Language.text("Применить")
            enabled: !!root.state && !root.busy && cursorSize.value !== root.state.size
            onClicked: {
                root.error = "";
                job.start(["cursor-theme", "size", String(cursorSize.value)]);
            }
        }
        SettingButton {
            text: Language.text("Системный размер")
            enabled: !!root.state?.customSize && !root.busy
            onClicked: {
                root.error = "";
                job.start(["cursor-theme", "size", "default"]);
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text !== ""
        wrapMode: Text.Wrap
        color: root.error ? Theme.error : Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize.md
        text: root.error || (installer.running ? Language.text("Установка Bibata в терминале…") : job.running ? Language.text("Загрузка…") : root.state && !root.state.installed ? Language.text("Bibata Modern Ice установится из AUR при выборе.") : "")
    }

    SettingText {
        text: Language.text("Тема курсора")
        color: Theme.textPrimary
        font.weight: Font.DemiBold
    }

    Repeater {
        model: root.state?.themes ?? []

        SettingButton {
            id: choice
            required property var modelData

            Layout.fillWidth: true
            implicitHeight: 50
            cornerRadius: Theme.radius.md
            text: modelData.id === "system" ? Language.text("Системный") : modelData.id.startsWith("Bibata-") ? modelData.id.replace(/-/g, " ") : modelData.id
            selected: root.state?.theme === modelData.id
            enabled: !root.busy
            Accessible.description: selected ? Language.text("Применена") : ""

            onClicked: {
                root.error = "";
                job.start(modelData.id === "system" ? ["cursor-theme", "system"] : ["cursor-theme", "select", modelData.id]);
            }

            contentItem: RowLayout {
                Text {
                    Layout.fillWidth: true
                    text: choice.text
                    color: choice.ink
                    font: choice.font
                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.preferredWidth: 105
                    Layout.preferredHeight: 36
                    visible: choice.modelData.preview.some(url => !!url)
                    radius: Theme.radius.sm
                    color: "#92929a"

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 4

                        Repeater {
                            model: choice.modelData.preview
                            Image {
                                required property string modelData
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                source: modelData
                                fillMode: Image.PreserveAspectFit
                                smooth: false
                            }
                        }
                    }
                }

                Text {
                    Layout.preferredWidth: 18
                    text: choice.selected ? "✓" : ""
                    color: choice.ink
                    font: choice.font
                }
            }
        }
    }

    DesktopSettingsJob {
        id: job
        onSucceeded: result => {
            root.state = result;
            cursorSize.value = result.size;
            if (result.installCommand) {
                installer.command = result.installCommand;
                installer.running = true;
            }
        }
        onFailed: message => root.error = message
    }

    Process {
        id: installer
        onExited: job.start(["cursor-theme", "apply-installed"])
    }
}
