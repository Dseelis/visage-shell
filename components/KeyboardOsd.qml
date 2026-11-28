import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core.compositor
import qs.core.config
import qs.core.theme

PanelWindow {
    id: root
    property string label: ""
    property string icon: "devices"
    property bool shown: false

    function show(message, symbol) {
        label = message;
        icon = symbol;
        shown = true;
        hide.restart();
    }

    readonly property string focusedOutput: Compositor.workspaces.find(w => w.is_focused)?.output ?? ""
    screen: Quickshell.screens.find(s => s.name === root.focusedOutput) ?? null
    visible: shown
    implicitWidth: 240
    implicitHeight: 50
    anchors.bottom: true
    margins.bottom: 44
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
    color: "transparent"

    Connections {
        target: Compositor
        function onKeyboardLayoutSwitched(name) {
            root.show(name, "devices");
        }
    }

    Process {
        command: ["/usr/bin/python3", Quickshell.shellDir + "/tools/caps-lock.py"]
        running: !!Quickshell.env("NIRI_SOCKET")
        stdout: SplitParser {
            onRead: value => {
                if (value === "on" || value === "off")
                    root.show(Language.text(value === "on" ? "Caps Lock включён" : "Caps Lock выключен"), "caps");
            }
        }
    }

    Timer { id: hide; interval: 1600; onTriggered: root.shown = false }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.xl
        color: Theme.surfaceElevated
        border.color: Theme.border

        RowLayout {
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 24)
            spacing: 9
            ShellIcon { name: root.icon; color: Theme.primary }
            Text {
                Layout.fillWidth: true
                text: root.label
                elide: Text.ElideRight
                textFormat: Text.PlainText
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize.md
                font.weight: Font.DemiBold
            }
        }
    }
}
