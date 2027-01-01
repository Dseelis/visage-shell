import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.components
import qs.core.config
import qs.core.theme

Rectangle {
    id: root

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property bool hasItems: !!player
    readonly property bool isPlaying: !!player && player.isPlaying
    readonly property real trackLength: player && player.lengthSupported ? Math.max(0, player.length) : 0
    readonly property bool canSeek: !!player && player.canSeek && trackLength > 0

    property real displayPosition: 0

    function formatTime(sec) {
        const s = Math.max(0, Math.floor(sec || 0));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return m + ":" + String(r).padStart(2, "0");
    }

    function syncPosition() {
        if (!player || !player.positionSupported) {
            displayPosition = 0;
            return;
        }
        if (!seekBar.dragging)
            displayPosition = Math.max(0, Math.min(trackLength > 0 ? trackLength : player.position, player.position));
    }

    onPlayerChanged: syncPosition()
    Component.onCompleted: syncPosition()

    Timer {
        interval: 500
        running: root.visible && root.isPlaying
        repeat: true
        onTriggered: root.syncPosition()
    }

    Connections {
        target: root.player
        function onPositionChanged() { root.syncPosition(); }
        function onTrackTitleChanged() { root.syncPosition(); }
    }

    implicitHeight: contentCol.implicitHeight + 24
    radius: Theme.radius.lg
    color: Theme.surfaceVariant
    border.width: Theme.borderWidth
    border.color: Theme.borderSubtle

    ColumnLayout {
        id: contentCol
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 12
        }
        spacing: 10

        // Превью обложки + название + исполнитель
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                implicitWidth: 56
                implicitHeight: 56
                radius: Theme.radius.md
                color: Theme.surfaceElevated
                border.width: Theme.borderWidth
                border.color: Theme.borderSubtle
                clip: true

                Image {
                    id: cover
                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    text: "♪"
                    color: Theme.textTertiary
                    font.family: Theme.fontFamily
                    font.pixelSize: 22
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: root.player?.trackTitle || Language.text("Без названия")
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.player?.trackArtist || root.player?.identity || ""
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.xs
                    elide: Text.ElideRight
                }
            }
        }

        // Волнистая полоса перемотки
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            visible: root.trackLength > 0

            WavySeekBar {
                id: seekBar
                Layout.fillWidth: true
                from: 0
                to: root.trackLength
                value: root.displayPosition
                playing: root.isPlaying
                interactive: root.canSeek
                onMoved: val => root.displayPosition = val
                onSeekFinished: val => {
                    if (root.player && root.player.canSeek)
                        root.player.position = val;
                    root.displayPosition = val;
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: root.formatTime(root.displayPosition)
                    color: Theme.textTertiary
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSize.xs
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: root.formatTime(root.trackLength)
                    color: Theme.textTertiary
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSize.xs
                }
            }
        }

        // Кнопки управления
        RowLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            spacing: 10

            Item { Layout.fillWidth: true }

            TonalButton {
                symbol: "back"
                enabled: !!root.player && root.player.canGoPrevious
                implicitWidth: 36
                implicitHeight: 36
                cornerRadius: Theme.radius.full
                onClicked: if (root.player) root.player.previous()
            }

            Rectangle {
                implicitWidth: 44
                implicitHeight: 38
                radius: Theme.radius.full
                color: playMouse.containsMouse ? Theme.accentHover : Theme.accent
                opacity: !!root.player && root.player.canTogglePlaying ? 1 : 0.45

                Text {
                    anchors.centerIn: parent
                    text: root.isPlaying ? "Ⅱ" : "▶"
                    color: Theme.onAccent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize.md
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: playMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !!root.player && root.player.canTogglePlaying
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.player) root.player.togglePlaying()
                }
            }

            TonalButton {
                symbol: "forward"
                enabled: !!root.player && root.player.canGoNext
                implicitWidth: 36
                implicitHeight: 36
                cornerRadius: Theme.radius.full
                onClicked: if (root.player) root.player.next()
            }

            Item { Layout.fillWidth: true }
        }
    }
}
