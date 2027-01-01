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
    signal screenshotRequested()

    placement: Config.barZone("controls") === "left" ? "left" : "right"
    dimBackground: false
    verticalMargin: Config.appearance.get("bar.side", "top") === "bottom" ? 8
        : Config.appearance.get("bar.height", 40) + Config.appearance.get("bar.margin", 0) + 6

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var adapter: Bluetooth.defaultAdapter

    readonly property var defaultSections: Config.defaultControlSections
    readonly property var visibleSections: {
        const order = Config.appearance.get("controls.sections", defaultSections) || defaultSections;
        const hidden = Config.appearance.get("controls.hidden", []) || [];
        return order.filter(id => !hidden.includes(id));
    }
    readonly property var enabledToggles: Config.appearance.get("controls.toggles", Config.defaultControlToggles) || []
    readonly property int notificationLimit: Math.max(1, Config.appearance.get("controls.notificationLimit", 15))

    PwObjectTracker { objects: [root.sink, root.source].filter(node => !!node) }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function formatNotifTime(ts) {
        if (!ts)
            return "";
        const d = new Date(ts);
        return d.toLocaleTimeString(Qt.locale(Language.code), "HH:mm");
    }

    ShellSurface {
        width: Math.max(1, Math.min(440, root.width - 2 * root.edgeMargin))
        height: Math.max(1, Math.min(drawerContent.implicitHeight + 36,
            root.height - root.verticalMargin - bottomInset))
        readonly property int bottomInset: Config.appearance.get("bar.side", "top") === "bottom"
            ? Config.appearance.get("bar.height", 40) + Config.appearance.get("bar.margin", 0) + 6 : 8

        ScrollView {
            anchors.fill: parent
            anchors.margins: 18
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                id: drawerContent
                width: parent.width
                spacing: 12

                Repeater {
                    model: root.visibleSections

                    delegate: Loader {
                        required property string modelData
                        Layout.fillWidth: true
                        visible: modelData !== "media" || !item || item.hasItems

                        sourceComponent: {
                            if (modelData === "header") return compHeader;
                            if (modelData === "toggles") return compToggles;
                            if (modelData === "sliders") return compSliders;
                            if (modelData === "media") return compMedia;
                            if (modelData === "calendar") return compCalendar;
                            if (modelData === "notifications") return compNotifications;
                            return null;
                        }
                    }
                }
            }
        }
    }

    // 1. Заголовок: часы, дата и кнопки действий
    Component {
        id: compHeader
        RowLayout {
            spacing: 6
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1
                Text {
                    Layout.fillWidth: true
                    text: Theme.visageStyle ? clock.date.toLocaleTimeString(Qt.locale(Language.code), "HH:mm")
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
                    font.pixelSize: Theme.fontSize.xs
                    elide: Text.ElideRight
                }
            }
            TonalButton {
                symbol: "edit"
                quiet: true
                Accessible.name: Language.text("Настроить центр управления")
                onClicked: root.settingsRequested("controls")
            }
            TonalButton {
                symbol: "settings"
                quiet: true
                Accessible.name: Language.text("Настройки")
                onClicked: root.settingsRequested("overview")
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
    }

    // 2. Быстрые переключатели 2x2
    Component {
        id: compToggles
        GridLayout {
            id: toggleGrid
            visible: root.enabledToggles.length > 0
            columns: width >= 340 ? 4 : width >= 270 ? 2 : 1
            rowSpacing: 8
            columnSpacing: 8

            Tile {
                visible: root.enabledToggles.includes("wifi")
                Layout.columnSpan: toggleGrid.columns === 4 ? 2 : 1
                symbol: "connectivity"
                text: "Wi-Fi"
                detail: Language.text(Networking.wifiEnabled ? "Включён" : "Выключен")
                selected: Networking.wifiEnabled
                enabled: Networking.wifiHardwareEnabled
                onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
            }
            Tile {
                visible: root.enabledToggles.includes("bluetooth")
                Layout.columnSpan: toggleGrid.columns === 4 ? 2 : 1
                symbol: "bluetooth"
                text: "Bluetooth"
                detail: Language.text(root.adapter?.enabled ? "Включён" : "Выключен")
                selected: root.adapter?.enabled ?? false
                enabled: !!root.adapter
                onClicked: root.adapter.enabled = !root.adapter.enabled
            }
            Tile {
                visible: root.enabledToggles.includes("dnd")
                compact: toggleGrid.columns === 4
                symbol: "notifications"
                text: Language.text("Не беспокоить")
                selected: NotificationCenter.dnd
                enabled: !NotificationCenter.gameDnd
                onClicked: Config.appearance.set("notifications.dnd", !NotificationCenter.manualDnd)
            }
            Tile {
                visible: root.enabledToggles.includes("theme")
                compact: toggleGrid.columns === 4
                symbol: "appearance"
                text: Language.text("Тема и акцент")
                onClicked: root.settingsRequested("appearance")
            }
            Tile {
                visible: root.enabledToggles.includes("microphone") && !!root.source?.audio
                compact: toggleGrid.columns === 4
                symbol: "microphone"
                text: Language.text("Микрофон")
                selected: !!root.source?.audio && !root.source.audio.muted
                onClicked: if (root.source?.audio) root.source.audio.muted = !root.source.audio.muted
            }
            Tile {
                visible: root.enabledToggles.includes("screen")
                compact: toggleGrid.columns === 4
                symbol: "screenshot"
                text: Language.text("Снимок экрана")
                onClicked: root.screenshotRequested()
            }
        }
    }

    // 3. Слайдеры громкости и яркости
    Component {
        id: compSliders
        ColumnLayout {
            visible: !!root.sink?.audio || ScreenBrightness.percent >= 0
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                visible: ScreenBrightness.percent >= 0
                spacing: 8
                M3Slider {
                    Layout.fillWidth: true
                    trackIcon: "sun"
                    from: 1
                    to: 100
                    value: Math.max(1, ScreenBrightness.percent)
                    Accessible.name: Language.text("Яркость")
                    onMoved: ScreenBrightness.setPercent(value)
                }
                TonalButton {
                    Layout.preferredWidth: 48
                    Layout.preferredHeight: 46
                    cornerRadius: 17
                    symbol: "moon"
                    filled: DeviceSettings.nightMode !== "off"
                    Accessible.name: Language.text("Ночной свет")
                    onClicked: Config.appearance.set("display.nightMode",
                        DeviceSettings.nightMode === "off" ? "always" : "off")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: !!root.sink?.audio
                spacing: 8
                M3Slider {
                    Layout.fillWidth: true
                    trackIcon: root.sink?.audio?.muted ? "mute" : "audio"
                    value: root.sink?.audio?.volume ?? 0
                    Accessible.name: Language.text("Громкость")
                    onMoved: if (root.sink?.audio) root.sink.audio.volume = value
                }
                TonalButton {
                    Layout.preferredWidth: 48
                    Layout.preferredHeight: 46
                    cornerRadius: 17
                    symbol: root.sink?.audio?.muted ? "mute" : "audio"
                    filled: root.sink?.audio?.muted ?? false
                    Accessible.name: Language.text(filled ? "Включить звук" : "Выключить звук")
                    onClicked: if (root.sink?.audio) root.sink.audio.muted = !root.sink.audio.muted
                }
            }
        }
    }

    // 4. Плеер с превью и волнистой полосой перемотки
    Component {
        id: compMedia
        ControlsMediaCard {
            visible: hasItems
        }
    }

    // 5. Календарь
    Component {
        id: compCalendar
        CalendarPanel {
            now: clock.date
            controlsActive: false
            showHeader: false
        }
    }

    // 6. История уведомлений
    Component {
        id: compNotifications
        Rectangle {
            implicitHeight: notifCol.implicitHeight + 20
            radius: Theme.radius.lg
            color: Theme.surfaceVariant
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle

            ColumnLayout {
                id: notifCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 10
                }
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    ShellIcon {
                        name: "notifications"
                        Layout.leftMargin: 4
                    }

                    Text {
                        text: Language.text("Уведомления")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.md
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        visible: NotificationCenter.history.length > 0
                        implicitWidth: Math.max(20, countText.implicitWidth + 10)
                        implicitHeight: 20
                        radius: Theme.radius.full
                        color: Theme.accentContainer

                        Text {
                            id: countText
                            anchors.centerIn: parent
                            text: NotificationCenter.history.length
                            color: Theme.onAccentContainer
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize.xs
                            font.weight: Font.DemiBold
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        visible: NotificationCenter.history.length > 0
                        implicitWidth: clearTxt.implicitWidth + 14
                        implicitHeight: 26
                        radius: Theme.radius.full
                        color: clearMouse.containsMouse ? Theme.interactiveHover : Theme.surface

                        Text {
                            id: clearTxt
                            anchors.centerIn: parent
                            text: Language.text("Очистить")
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.xs
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationCenter.clearHistory()
                        }
                    }

                    TonalButton {
                        symbol: "settings"
                        quiet: true
                        implicitWidth: 28
                        implicitHeight: 28
                        Accessible.name: Language.text("Настройки уведомлений")
                        onClicked: root.settingsRequested("notifications")
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    Layout.bottomMargin: 4
                    horizontalAlignment: Text.AlignHCenter
                    visible: NotificationCenter.history.length === 0
                    text: Language.text("Нет уведомлений")
                    color: Theme.textTertiary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                }

                Repeater {
                    model: NotificationCenter.history.slice(0, root.notificationLimit)

                    delegate: Rectangle {
                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        implicitHeight: itemCol.implicitHeight + 16
                        radius: Theme.radius.md
                        color: Theme.surface
                        border.width: Theme.borderWidth
                        border.color: Theme.borderSubtle

                        ColumnLayout {
                            id: itemCol
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: 8
                            }
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.app || Language.text("Система")
                                    color: Theme.accent
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize.xs
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: root.formatNotifTime(modelData.time)
                                    color: Theme.textTertiary
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSize.xs
                                }

                                Rectangle {
                                    implicitWidth: 20
                                    implicitHeight: 20
                                    radius: Theme.radius.full
                                    color: rmMouse.containsMouse ? Theme.interactiveHover : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "✕"
                                        color: Theme.textTertiary
                                        font.pixelSize: 9
                                    }

                                    MouseArea {
                                        id: rmMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: NotificationCenter.removeHistory(index)
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: text.length > 0
                                text: modelData.title || ""
                                textFormat: Text.PlainText
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.sm
                                font.weight: Font.DemiBold
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: text.length > 0
                                text: modelData.body || ""
                                textFormat: Text.PlainText
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize.xs
                                wrapMode: Text.WordWrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                readonly property string imgSrc: modelData.image || ""
                                visible: imgSrc.length > 0 && histImg.status === Image.Ready
                                implicitHeight: 120
                                radius: Theme.radius.sm
                                color: Theme.surfaceVariant
                                clip: true

                                Image {
                                    id: histImg
                                    anchors.fill: parent
                                    source: parent.imgSrc
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component Tile: TonalButton {
        id: tile
        property string detail: ""
        property bool compact: false
        Accessible.name: text
        ToolTip.visible: compact && hovered
        ToolTip.text: text
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 62
        cornerRadius: Math.round(22 * Theme.radiusScale)
        filled: selected

        contentItem: RowLayout {
            spacing: 8
            Rectangle {
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: width / 2
                color: tile.selected ? Theme.interactivePressed : Theme.surfaceElevated
                ShellIcon { anchors.centerIn: parent; name: tile.symbol; color: tile.ink }
            }
            ColumnLayout {
                visible: !tile.compact
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: tile.text
                    font: tile.font
                    color: tile.ink
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: !!text
                    text: tile.detail
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                    color: tile.selected ? tile.ink : Theme.textSecondary
                    elide: Text.ElideRight
                }
            }
        }
    }
}
