import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core.compositor
import qs.core.theme
import qs.core.utils
import "../core/compositor/niri/WindowKinds.js" as WindowKinds

PanelWindow {
    id: root

    readonly property var activeWindow: Compositor.focusedWindow
    readonly property string output: Compositor.workspaces.find(w => w.id === activeWindow?.workspace_id)?.output ?? ""
    readonly property var outputScreen: Quickshell.screens.find(s => s.name === root.output) ?? null
    readonly property bool fullscreen: {
        const size = activeWindow?.layout?.tile_size;
        return !!(outputScreen && size && !activeWindow.is_floating
            && Math.abs(size[0] - outputScreen.width) <= 2
            && Math.abs(size[1] - outputScreen.height) <= 2);
    }
    readonly property var pipWindow: {
        if (!fullscreen)
            return null;
        const players = Compositor.windows.filter(w => w.id !== activeWindow.id && w.is_floating
            && WindowKinds.isPictureInPicture(w));
        return players.find(w => w.workspace_id === activeWindow.workspace_id) ?? players[0] ?? null;
    }
    property string frame: ""

    screen: outputScreen
    visible: !!pipWindow && !!frame
    implicitWidth: Math.min(360, Math.round((outputScreen?.width ?? 1080) / 3))
    implicitHeight: Math.round(implicitWidth * 9 / 16)
    anchors { bottom: true; right: true }
    margins { bottom: 18; right: 18 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "visage-pip"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
    color: "transparent"

    onPipWindowChanged: if (!pipWindow) frame = ""

    Process {
        command: root.pipWindow ? ["/usr/bin/python3", Quickshell.shellDir + "/tools/niri-pip.py",
            String(root.pipWindow.id)] : []
        running: !!root.pipWindow
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                if (root.pipWindow)
                    root.frame = "data:image/jpeg;base64," + line;
            }
        }
        stderr: SplitParser { onRead: line => Logger.warning("PiP", line) }
        onExited: root.frame = ""
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.surface
        border.color: Theme.border
        border.width: 1
        Image {
            anchors.fill: parent
            anchors.margins: 1
            source: root.frame
            cache: false
            fillMode: Image.PreserveAspectFit
        }
    }
}
