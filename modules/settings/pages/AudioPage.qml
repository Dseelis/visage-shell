import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.core.config
import qs.core.services
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: Theme.spacing.md

    property string section: "main"
    property bool foreground: visible
    signal audioSectionRequested(string section)
    signal openPage(string page)

    readonly property var nodes: Pipewire.nodes.values
    readonly property var audioNodes: nodes.filter(node => node.audio !== null)
    readonly property var streamNodes: audioNodes.filter(node => node.isStream)
    PwObjectTracker { objects: root.visible && root.section === "main" ? root.nodes : [] }
    readonly property var micLinks: Pipewire.linkGroups.values.filter(link =>
        link.source === Pipewire.defaultAudioSource && link.target?.isStream)
    PwObjectTracker { objects: root.visible && root.section === "main" ? root.micLinks : [] }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        SettingButton {
            Layout.fillWidth: true
            text: Language.text("Звук")
            selected: root.section === "main"
            onClicked: root.audioSectionRequested("main")
        }

        SettingButton {
            Layout.fillWidth: true
            text: Language.text("Эквалайзер")
            selected: root.section === "equalizer"
            onClicked: root.audioSectionRequested("equalizer")
        }
    }

    EqualizerOptions {
        Layout.fillWidth: true
        visible: root.section === "equalizer"
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: root.section === "main"
        spacing: Theme.spacing.md

        Rectangle {
            Layout.fillWidth: true
            visible: root.micLinks.some(link => link.state === PwLinkState.Active) || !Pipewire.ready
            implicitHeight: statusText.implicitHeight + Theme.spacing.md * 2
            radius: Theme.radius.md
            color: Theme.surfaceVariant
            border.width: Theme.borderWidth
            border.color: !Pipewire.ready ? Theme.error : Theme.warning

            SettingText {
                id: statusText
                anchors { verticalCenter: parent.verticalCenter; left: parent.left; right: parent.right; margins: Theme.spacing.md }
                color: !Pipewire.ready ? Theme.error : Theme.warning
                text: !Pipewire.ready ? Language.text("PipeWire недоступен") : Language.text("Микрофон используется")
            }
        }

        // Card: Output & Input devices
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: devicesCol.implicitHeight + Theme.spacing.lg * 2
            radius: Theme.radius.lg
            color: Theme.surfaceVariant
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: devicesCol
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
                spacing: Theme.spacing.md

                AudioOutputPicker {
                    Layout.fillWidth: true
                    active: root.foreground && visible
                    onBluetoothRequested: root.openPage("bluetooth")
                }

                AudioVolumeRow {
                    Layout.fillWidth: true
                    node: Pipewire.defaultAudioSink
                    label: Language.text("Громкость")
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.borderSubtle
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    Text {
                        text: Language.text("Микрофон")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Font.Medium
                    }

                    VisageComboBox {
                        Layout.fillWidth: true
                        model: root.audioNodes.filter(node => !node.isStream && !node.isSink)
                        textRole: "description"
                        currentIndex: model.indexOf(Pipewire.defaultAudioSource)
                        onActivated: index => Pipewire.preferredDefaultAudioSource = model[index]
                    }

                    AudioVolumeRow {
                        Layout.fillWidth: true
                        node: Pipewire.defaultAudioSource
                        label: Language.text("Громкость")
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

            ColumnLayout {
                id: soundCol
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
                spacing: Theme.spacing.sm

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: Language.text("Звук уведомлений")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        font.weight: Font.Medium
                    }

                    VisageSwitch {
                        checked: Config.appearance.get("notifications.sound", false)
                        Accessible.name: Language.text("Звук уведомлений")
                        onToggled: Config.appearance.set("notifications.sound", checked)
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacing.sm

                    VisageComboBox {
                        Layout.fillWidth: true
                        Accessible.name: Language.text("Звук уведомлений")
                        readonly property var sounds: ["message", "message-new-instant", "bell", "complete", "dialog-information", "audio-volume-change", "classic-icq", "settings-boop", "settings-ding", "settings-dong", "pc2k-notify", "pc2k-volume"]
                        model: ["Сообщение", "Чат", "Колокольчик", "Завершение", "Информация", "Щелчок", "ICQ", "Boop", "Ding", "Dong", "PC2K Notify", "PC2K Volume"].map(label => Language.text(label))
                        currentIndex: Math.max(0, sounds.indexOf(NotificationCenter.soundName))
                        onActivated: index => Config.appearance.set("notifications.soundName", sounds[index])
                    }

                    SettingButton {
                        text: Language.text("Прослушать")
                        enabled: !NotificationCenter.soundPlaying
                        onClicked: NotificationCenter.playSound()
                    }
                }

                SettingText {
                    visible: !!text
                    text: NotificationCenter.soundError
                    color: Theme.error
                }
            }
        }

        // Card: Per-app volume mixer
        Rectangle {
            visible: root.streamNodes.length > 0
            Layout.fillWidth: true
            implicitHeight: streamsCol.implicitHeight + Theme.spacing.lg * 2
            radius: Theme.radius.lg
            color: Theme.surfaceVariant
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: streamsCol
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: Theme.spacing.lg }
                spacing: Theme.spacing.sm

                Text {
                    text: Language.text("Громкость приложений")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: root.streamNodes
                    AudioVolumeRow {
                        required property var modelData
                        Layout.fillWidth: true
                        node: modelData
                        label: modelData.description || modelData.name
                    }
                }
            }
        }
    }
}
