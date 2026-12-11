import QtQuick
import QtQuick.Controls.Basic
import Quickshell.Services.Pipewire
import QtQuick.Layouts
import qs.components
import qs.core.config
import qs.core.services
import qs.core.theme

Rectangle {
    id: root
    property bool controlsActive: true
    property bool showHeader: true
    required property date now
    property date month: new Date(now.getFullYear(), now.getMonth(), 1)
    readonly property var locale: Qt.locale(Language.code)
    signal dismissed()
    signal settingsRequested()
    implicitWidth: 352
    implicitHeight: panel.implicitHeight + 24
    color: Theme.surface
    radius: Theme.radius.xl

    ColumnLayout {
        id: panel
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            visible: root.showHeader
            implicitHeight: Math.max(98, day.implicitHeight + 24)
            radius: Theme.radius.lg
            color: Theme.accentContainer

            RowLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12
                DialClock { now: root.now; Layout.preferredWidth: 68; Layout.preferredHeight: 68 }
                ColumnLayout {
                    id: day
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        text: root.now.toLocaleTimeString(root.locale, "HH:mm")
                        font.family: Theme.fontFamily
                        font.pixelSize: 30 * Theme.textScale
                        color: Theme.onAccentContainer
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.now.toLocaleDateString(root.locale, "dddd, d MMM")
                        color: Theme.onAccentContainer
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.sm
                        wrapMode: Text.Wrap
                    }
                }
                TonalButton {
                    symbol: "close"
                    quiet: true
                    Accessible.name: Language.text("Закрыть календарь")
                    onClicked: root.dismissed()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: dates.implicitHeight + 20
            radius: Theme.radius.lg
            color: Theme.surfaceVariant
            ColumnLayout {
                id: dates
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        text: root.month.toLocaleDateString(root.locale, "MMMM yyyy")
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize.lg
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    TonalButton {
                        symbol: "back"; quiet: true
                        Accessible.name: Language.text("Предыдущий месяц")
                        onClicked: root.month = new Date(root.month.getFullYear(), root.month.getMonth() - 1, 1)
                    }
                    TonalButton {
                        symbol: "forward"; quiet: true
                        Accessible.name: Language.text("Следующий месяц")
                        onClicked: root.month = new Date(root.month.getFullYear(), root.month.getMonth() + 1, 1)
                    }
                }
                DayOfWeekRow {
                    Layout.fillWidth: true
                    locale: root.locale
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.sm
                    palette.text: Theme.textSecondary
                }
                MonthGrid {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 6 * Math.max(root.showHeader ? 28 : 22, Theme.fontSize.md + 8)
                    month: root.month.getMonth()
                    year: root.month.getFullYear()
                    locale: root.locale
                    delegate: Item {
                        required property var model
                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height)
                            height: width
                            radius: width / 2
                            color: model.today ? Theme.primary : "transparent"
                        }
                        Text {
                            anchors.centerIn: parent
                            text: model.day
                            color: model.today ? Theme.onPrimary : model.month === root.month.getMonth()
                                ? Theme.textPrimary : Theme.textTertiary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize.md
                        }
                    }
                }
                TonalButton {
                    Layout.alignment: Qt.AlignHCenter
                    quiet: true
                    text: Language.text("Сегодня")
                    onClicked: root.month = new Date(root.now.getFullYear(), root.now.getMonth(), 1)
                }
            }
        }

        Loader {
            active: root.controlsActive
            visible: active && !!item?.available
            Layout.fillWidth: true
            sourceComponent: RowLayout {
                id: volumeRow
                readonly property var sink: Pipewire.defaultAudioSink
                readonly property var audio: sink?.audio
                readonly property bool available: !!audio
                PwObjectTracker { objects: volumeRow.sink ? [volumeRow.sink] : [] }
                TonalButton {
                    symbol: volumeRow.audio?.muted ? "mute" : "audio"
                    Accessible.name: Language.text(volumeRow.audio?.muted ? "Включить звук" : "Без звука")
                    onClicked: if (volumeRow.audio) volumeRow.audio.muted = !volumeRow.audio.muted
                }
                Slider {
                    Layout.fillWidth: true
                    Accessible.name: Language.text("Громкость")
                    value: volumeRow.audio?.volume ?? 0
                    palette.highlight: Theme.primary
                    palette.mid: Theme.surfaceElevated
                    onMoved: if (volumeRow.audio) volumeRow.audio.volume = value
                }
                Text {
                    text: Math.round((volumeRow.audio?.volume ?? 0) * 100) + "%"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                }
            }
        }

        RowLayout {
            visible: root.showHeader
            Layout.fillWidth: true
            TonalButton {
                Layout.fillWidth: true
                cornerRadius: Theme.radius.md
                symbol: "moon"
                text: Language.text("Не беспокоить")
                selected: NotificationCenter.dnd
                enabled: !NotificationCenter.gameDnd
                Accessible.checkable: true
                Accessible.checked: selected
                onClicked: Config.appearance.set("notifications.dnd", !NotificationCenter.manualDnd)
            }
            TonalButton {
                symbol: "settings"
                Accessible.name: Language.text("Настройки")
                onClicked: root.settingsRequested()
            }
        }
    }
}
