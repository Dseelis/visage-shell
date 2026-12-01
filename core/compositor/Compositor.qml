pragma Singleton
import QtQuick
import Quickshell
import qs.core.events
import qs.core.utils
import qs.core.compositor.niri

Singleton {
    id: root

    readonly property string backend: "niri"
    readonly property string status: niri.status
    readonly property var workspaces: niri.workspaces
    readonly property var windows: niri.windows
    readonly property var focusedWindow: niri.focusedWindow
    property var wallpaperPlayback: ({})

    readonly property var keyboardLayouts: niri.keyboardLayouts
    readonly property int keyboardLayoutIndex: niri.keyboardLayoutIndex
    signal keyboardLayoutSwitched(string name)

    function workspacesForOutput(output) {
        const visible = workspaces.filter(workspace => workspace.output === output);
        const managed = visible.filter(workspace => /^visage-\d+$/.test(workspace.name || ""));
        return managed.length
            ? managed.sort((a, b) => Number(a.name.slice(7)) - Number(b.name.slice(7)))
            : visible;
    }

    function switchKeyboardLayout() { niri.action(["switch-layout", "next"]); }
    function screenshotRegion() { niri.action(["screenshot", "--show-pointer", "false"]); }

    // список имён мониторов, выведенный из workspaces
    readonly property var monitors: {
        const set = {};
        for (const w of niri.workspaces)
            set[w.output] = true;
        return Object.keys(set);
    }

    function connect() { niri.connect(); }
    function reconnect() { niri.reconnect(); }
    function disconnect() { niri.disconnect(); }

    function focusWindow(id) { niri.focusWindow(id); }

    function focusWorkspace(workspace) {
        niri.focusWorkspace(workspace.id);
    }

    property string orderedMembership: ""

    function orderManagedWorkspaces() {
        if (ordering.running || status !== "connected")
            return;
        const names = workspaces.filter(workspace => /^visage-\d+$/.test(workspace.name || ""))
            .map(workspace => String(workspace.output) + "/" + workspace.name).sort();
        const membership = names.join(",");
        if (!membership || membership === orderedMembership)
            return;
        orderedMembership = membership;
        ordering.start(["order-workspaces"]);
    }

    DesktopSettingsJob {
        id: ordering
        onSucceeded: result => {
            Logger.info("Compositor", "Visage workspace order: " + result.order.join(", "));
            Qt.callLater(root.orderManagedWorkspaces);
        }
        onFailed: message => Logger.warning("Compositor", message)
    }

    NiriBackend {
        id: niri
        onKeyboardLayoutSwitched: name => root.keyboardLayoutSwitched(name)
    }

    Connections {
        target: niri
        function onWorkspacesChanged() {
            Events.emit("compositor.workspaceChanged", niri.workspaces);
            Qt.callLater(root.orderManagedWorkspaces);
        }
        function onStatusChanged() {
            if (niri.status !== "connected")
                root.orderedMembership = "";
            Events.emit("compositor.statusChanged", niri.status);
        }
        function onFocusedWindowChanged() { Events.emit("compositor.activeWindowChanged", niri.focusedWindow); }
    }
}
