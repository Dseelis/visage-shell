import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs.core.theme

PanelWindow {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio
    readonly property real level: audio?.muted ? 0 : audio?.volume ?? 0
    property bool shown: false
    visible: shown && !!audio
    implicitWidth: 230
    implicitHeight: 56
    anchors.bottom: true
    margins.bottom: 44
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }

    function appear() {
        if (Pipewire.ready && audio) {
            shown = true;
            hide.restart();
        }
    }

    Connections {
        target: root.audio ?? null
        function onVolumeChanged() { root.appear(); }
        function onMutedChanged() { root.appear(); }
    }
    Timer { id: hide; interval: 1500; onTriggered: root.shown = false }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.xl
        color: Theme.surfaceElevated
        border.color: Theme.border
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 12
            ShellIcon { name: root.audio?.muted ? "mute" : "audio"; color: Theme.textPrimary }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 10
                radius: Theme.radius.full
                color: Theme.surfaceVariant
                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, root.level))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.primary
                    Behavior on width { NumberAnimation { duration: Theme.duration.fast } }
                }
            }
            Text {
                text: Math.round(root.level * 100) + "%"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }
        }
    }
}
