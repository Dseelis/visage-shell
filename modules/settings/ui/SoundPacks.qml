pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.services
import qs.core.utils

ColumnLayout {
    id: root
    readonly property var packs: [
        {name: Language.text("Стандартные звуки"), sounds: [
            ["message", "Сообщение"], ["message-new-instant", "Чат"], ["bell", "Колокольчик"],
            ["complete", "Завершение"], ["dialog-information", "Информация"], ["audio-volume-change", "Щелчок"]
        ]},
        {name: "AngelOS", sounds: [
            ["classic-icq", "ICQ"], ["settings-boop", "Boop"], ["settings-ding", "Ding"],
            ["settings-dong", "Dong"], ["pc2k-notify", "PC2K Notify"], ["pc2k-volume", "PC2K Volume"]
        ]}
    ]
    property string error: ""
    DesktopSettingsJob {
        id: preview
        onFailed: message => root.error = message
    }
    VisageSwitch {
        text: Language.text("Звук уведомлений")
        checked: Config.appearance.get("notifications.sound", false)
        onToggled: Config.appearance.set("notifications.sound", checked)
    }
    Repeater {
        model: root.packs
        ColumnLayout {
            id: pack
            required property var modelData
            Layout.fillWidth: true
            SettingText { text: pack.modelData.name }
            Repeater {
                model: pack.modelData.sounds
                RowLayout {
                    id: entry
                    required property var modelData
                    Layout.fillWidth: true
                    SettingButton {
                        Layout.fillWidth: true
                        text: Language.text(entry.modelData[1])
                        selected: NotificationCenter.soundName === entry.modelData[0]
                        onClicked: Config.appearance.set("notifications.soundName", entry.modelData[0])
                    }
                    SettingButton {
                        text: Language.text("Прослушать")
                        enabled: !preview.running
                        onClicked: {
                            root.error = "";
                            preview.start(["sound-preview", entry.modelData[0]]);
                        }
                    }
                }
            }
        }
    }
    SettingText { visible: !!root.error; text: root.error }
}
