import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell.Services.Mpris
import qs.core.theme

RowLayout {
    id: root
    readonly property var player: Mpris.players.values.find(player => player.isPlaying) ?? Mpris.players.values[0]
    readonly property bool hasItems: !!player
    spacing: 4
    Text {
        text: root.player?.trackTitle || ""
        width: Math.min(implicitWidth, 150)
        Layout.maximumWidth: 150
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        elide: Text.ElideRight
    }
    ToolButton { text: "‹"; enabled: !!root.player; onClicked: root.player.previous() }
    ToolButton { text: root.player?.isPlaying ? "Ⅱ" : "▶"; enabled: !!root.player; onClicked: root.player.togglePlaying() }
    ToolButton { text: "›"; enabled: !!root.player; onClicked: root.player.next() }
}
