import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import qs.core.config
import qs.core.theme
RowLayout {
    id: root
    required property var node
    required property string label
    property bool showPercent: false
    visible: !!node?.audio
    SettingText {
        text: root.label
        Layout.minimumWidth: 0
        maximumLineCount: root.showPercent ? 2 : 2147483647
        elide: root.showPercent ? Text.ElideRight : Text.ElideNone
    }
    Slider {
        Layout.preferredWidth: root.showPercent ? 110 : 136
        from: 0
        to: 1
        value: root.node?.audio?.volume ?? 0
        onMoved: if (root.node?.audio) root.node.audio.volume = value
        Accessible.name: root.label
        palette.highlight: Theme.accent
    }
    Text {
        visible: root.showPercent
        Layout.preferredWidth: visible ? implicitWidth : 0
        text: Math.round((root.node?.audio?.volume ?? 0) * 100) + "%"
        color: Theme.textSecondary
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSize.sm
    }
    SettingButton {
        text: root.node?.audio?.muted ? Language.text("Включить звук") : Language.text("Без звука")
        onClicked: if (root.node?.audio) root.node.audio.muted = !root.node.audio.muted
    }
}
