import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import qs.components
import qs.core.config
import qs.core.services
import qs.core.theme
import "../bar/ui"

OverlayWindow {
    id: root

    signal settingsRequested(string page)
    signal powerRequested()

    placement: Theme.amaterasu ? "left" : "right"
    dimBackground: !Theme.amaterasu
    verticalMargin: Config.appearance.get("bar.side", "top") === "bottom" ? 8
        : Config.appearance.get("bar.height", 40) + Config.appearance.get("bar.margin", 0) + 6

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var adapter: Bluetooth.defaultAdapter

    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle {
        width: Math.max(1, Math.min(Theme.amaterasu ? 332 : 392, root.width - 2 * root.edgeMargin))
        height: Math.max(1, Math.min(Theme.amaterasu ? root.height : drawerContent.implicitHeight + 24,
            root.height - root.verticalMargin - bottomInset))
        readonly property int bottomInset: Config.appearance.get("bar.side", "top") === "bottom"
            ? Config.appearance.get("bar.height", 40) + Config.appearance.get("bar.margin", 0) + 6 : 8
        radius: Theme.amaterasu ? 8 : Theme.radius.xl
        color: Theme.surface
        border.width: Theme.borderWidth
        border.color: Theme.borderStrong

        ScrollView {
            anchors.fill: parent
            anchors.margins: 12
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                id: drawerContent
                width: parent.width
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            Layout.fillWidth: true
                            text: Theme.amaterasu ? clock.date.toLocaleTimeString(Qt.locale(Language.code), "HH:mm")
                                : Language.text("Быстрые настройки")
                            font.family: Theme.headingFamily
                            font.pixelSize: Theme.fontSize.xxl
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: clock.date.toLocaleDateString(Qt.locale(Language.code), "dddd, d MMMM")
                            color: Theme.textSecondary
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.sm
                            elide: Text.ElideRight
                        }
                    }
                    TonalButton {
                        symbol: "settings"
                        Accessible.name: Language.text("Настройки")
                        onClicked: root.settingsRequested("")
                    }
                    TonalButton {
                        symbol: "power"
                        Accessible.name: Language.text("Питание и сессия")
                        onClicked: root.powerRequested()
                    }
                    TonalButton {
                        symbol: "close"
                        Accessible.name: Language.text("Закрыть")
                        onClicked: root.closeRequested()
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: width >= 270 ? 2 : 1
                    Tile {
                        symbol: "connectivity"
                        text: "Wi-Fi"
                        selected: Networking.wifiEnabled
                        enabled: Networking.wifiHardwareEnabled
                        onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                    }
                    Tile {
                        symbol: "bluetooth"
                        text: "Bluetooth"
                        selected: root.adapter?.enabled ?? false
                        enabled: !!root.adapter
                        onClicked: root.adapter.enabled = !root.adapter.enabled
                    }
                    Tile {
                        symbol: "notifications"
                        text: Language.text("Не беспокоить")
                        selected: NotificationCenter.dnd
                        enabled: !NotificationCenter.gameDnd
                        onClicked: Config.appearance.set("notifications.dnd", !NotificationCenter.manualDnd)
                    }
                    Tile {
                        symbol: "appearance"
                        text: Language.text("Тема и акцент")
                        onClicked: root.settingsRequested("appearance")
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: !!root.sink?.audio
                    TonalButton {
                        symbol: root.sink?.audio?.muted ? "mute" : "audio"
                        Accessible.name: Language.text("Звук")
                        onClicked: if (root.sink?.audio) root.sink.audio.muted = !root.sink.audio.muted
                    }
                    M3Slider {
                        Layout.fillWidth: true
                        value: root.sink?.audio?.volume ?? 0
                        Accessible.name: Language.text("Громкость")
                        onMoved: if (root.sink?.audio) root.sink.audio.volume = value
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: ScreenBrightness.percent >= 0
                    ShellIcon { name: "sun" }
                    M3Slider {
                        Layout.fillWidth: true
                        from: 1
                        to: 100
                        value: Math.max(1, ScreenBrightness.percent)
                        Accessible.name: Language.text("Яркость")
                        onMoved: ScreenBrightness.setPercent(value)
                    }
                }

                Loader {
                    Layout.fillWidth: true
                    active: Theme.amaterasu
                    visible: active
                    sourceComponent: ColumnLayout {
                        MediaWidget {
                            Layout.fillWidth: true
                            visible: hasItems
                        }
                        CalendarPanel {
                            Layout.fillWidth: true
                            now: clock.date
                            controlsActive: false
                            showHeader: false
                        }
                    }
                }

                Tile {
                    symbol: "notifications"
                    text: Language.text("Уведомления")
                    onClicked: root.settingsRequested("notifications")
                }

                Repeater {
                    model: Theme.amaterasu ? [] : NotificationCenter.history.slice(0, 4)
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: notification.implicitHeight + 16
                        radius: Theme.radius.md
                        color: Theme.surfaceVariant
                        Text {
                            id: notification
                            width: parent.width - 20
                            anchors.centerIn: parent
                            text: [modelData.app, modelData.title, modelData.body].filter(Boolean).join("\n")
                            textFormat: Text.PlainText
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.md
                            wrapMode: Text.WrapAnywhere
                            maximumLineCount: 4
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }

    component Tile: TonalButton {
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: Theme.amaterasu ? 38 : 48
        cornerRadius: Theme.amaterasu ? 6 : Theme.radius.lg
        textAlignment: Text.AlignLeft
    }
}
