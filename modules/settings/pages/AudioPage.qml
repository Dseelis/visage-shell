import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.core.config
import qs.core.services
import qs.core.theme
import "../ui"

ColumnLayout {
    id: root
    spacing: 12
    property string section: "main"
    signal audioSectionRequested(string section)
    readonly property var nodes: Pipewire.nodes.values
    readonly property var audioNodes: nodes.filter(node => node.audio !== null)
    PwObjectTracker { objects: root.visible && root.section === "main" ? root.nodes : [] }
    readonly property var micLinks: Pipewire.linkGroups.values.filter(link =>
        link.source === Pipewire.defaultAudioSource && link.target?.isStream)
    PwObjectTracker { objects: root.visible && root.section === "main" ? root.micLinks : [] }
    RowLayout {
        Layout.fillWidth: true
        SettingButton {
            text: Language.text("Звук")
            selected: root.section === "main"
            onClicked: root.audioSectionRequested("main")
        }
        SettingButton {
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
        spacing: 12
        SettingText {
            visible: root.micLinks.some(link => link.state === PwLinkState.Active)
            color: Theme.warning
            text: Language.text("Микрофон используется")
        }
        SettingText { visible: !Pipewire.ready; text: Language.text("PipeWire недоступен") }
        Repeater {
            model: [
                { title: Language.text("Устройство вывода"), sink: true, current: Pipewire.defaultAudioSink },
                { title: Language.text("Микрофон"), sink: false, current: Pipewire.defaultAudioSource }
            ]
            ColumnLayout {
                id: section
                Layout.fillWidth: true
                required property var modelData
                SettingText { text: section.modelData.title; color: Theme.textPrimary }
                VisageComboBox {
                    Layout.fillWidth: true
                    model: root.audioNodes.filter(node => !node.isStream && node.isSink === section.modelData.sink)
                    textRole: "description"
                    currentIndex: model.indexOf(section.modelData.current)
                    onActivated: index => {
                        if (section.modelData.sink)
                            Pipewire.preferredDefaultAudioSink = model[index];
                        else
                            Pipewire.preferredDefaultAudioSource = model[index];
                    }
                }
                AudioVolumeRow { Layout.fillWidth: true; node: section.modelData.current; label: Language.text("Громкость") }
            }
        }
        VisageSwitch {
            text: Language.text("Звук уведомлений")
            checked: Config.appearance.get("notifications.sound", false)
            onToggled: Config.appearance.set("notifications.sound", checked)
        }
        RowLayout {
            Layout.fillWidth: true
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
        SettingText { visible: !!text; text: NotificationCenter.soundError; color: Theme.error }
        SettingText { text: Language.text("Громкость приложений"); color: Theme.textPrimary }
        Repeater {
            model: root.audioNodes.filter(node => node.isStream)
            AudioVolumeRow {
                required property var modelData
                Layout.fillWidth: true
                node: modelData
                label: modelData.description || modelData.name
            }
        }
    }
}
