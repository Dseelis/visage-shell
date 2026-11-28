import QtQuick
import Quickshell
import Quickshell.Io
import qs.core.utils
import "WindowKinds.js" as WindowKinds

Scope {
    id: root

    readonly property string socketPath: Quickshell.env("NIRI_SOCKET") || ""

    // unavailable | disconnected | connected
    property string status: socketPath === "" ? "unavailable" : "disconnected"
    property var workspaces: []      // как в Niri: id, idx, name, output, is_active, is_focused, is_urgent, active_window_id
    property var windows: []         // id, title, app_id, workspace_id, is_focused, ...
    property var focusedWindow: null
    property var keyboardLayouts: []
    property int keyboardLayoutIndex: -1
    signal keyboardLayoutSwitched(string name)

    property bool _wantConnection: false

    // ---------- connection ----------

    function connect() {
        if (socketPath === "") {
            Logger.warning("NiriBackend", "NIRI_SOCKET is not set (not running inside Niri?)");
            return;
        }
        _wantConnection = true;
        sock.connected = true;
    }

    function disconnect() {
        _wantConnection = false;
        reconnectTimer.stop();
        sock.connected = false;
    }

    function reconnect() {
        disconnect();
        connect();
    }

    // ---------- commands (пока через niri msg) ----------

    function action(args) {
        Quickshell.execDetached(["niri", "msg", "action"].concat(args));
    }

    function focusWindow(id) {
        action(["focus-window", "--id", String(id)]);
    }

    function focusWorkspace(id) {
        if (socketPath && Number.isSafeInteger(id)) {
            workspaceRequest.next = id;
            workspaceRequest.send();
        }
    }

    Scope {
        id: workspaceRequest
        property var next: null
        property var inFlight: null

        function send() {
            if (inFlight !== null || next === null)
                return;
            inFlight = next;
            next = null;
            timeout.restart();
            channel.connected = true;
        }

        function complete() {
            channel.connected = false;
            timeout.stop();
            inFlight = null;
            send();
        }

        Socket {
            id: channel
            path: root.socketPath
            onConnectedChanged: {
                if (connected) {
                    const request = {Action: {FocusWorkspace: {reference: {Id: workspaceRequest.inFlight}}}};
                    write(JSON.stringify(request) + "\n");
                    flush();
                }
            }
            onError: Qt.callLater(workspaceRequest.complete)
            parser: SplitParser {
                onRead: line => {
                    const reply = JSON.parse(line);
                    if (reply.Err !== undefined)
                        Logger.warning("NiriBackend", reply.Err);
                    Qt.callLater(workspaceRequest.complete);
                }
            }
        }

        Timer {
            id: timeout
            interval: 500
            onTriggered: workspaceRequest.complete()
        }
    }

    // ---------- event stream ----------

    function _handleLine(line) {
        if (!line)
            return;

        let msg;
        try {
            msg = JSON.parse(line);
        } catch (e) {
            Logger.warning("NiriBackend", "bad JSON from niri: " + line);
            return;
        }

        if (msg.Ok !== undefined)    // ответ на запрос EventStream
            return;
        if (msg.Err !== undefined) {
            Logger.error("NiriBackend", "niri error: " + msg.Err);
            return;
        }

        const keys = Object.keys(msg);
        if (keys.length === 1)
            _handleEvent(keys[0], msg[keys[0]]);
    }

    function _sortWorkspaces(list) {
        return list.slice().sort((a, b) =>
            a.output === b.output ? a.idx - b.idx : String(a.output).localeCompare(String(b.output)));
    }

    function _syncFocused() {
        focusedWindow = windows.find(w => w.is_focused) || null;
    }

    function _keepFloating(window) {
        if (!window.is_floating && WindowKinds.alwaysFloating(window))
            action(["move-window-to-floating", "--id", String(window.id)]);
    }

    function _handleEvent(name, p) {
        switch (name) {
        case "KeyboardLayoutsChanged":
            keyboardLayouts = p.keyboard_layouts.names;
            keyboardLayoutIndex = p.keyboard_layouts.current_idx;
            Logger.info("NiriBackend", "keyboard layouts: " + keyboardLayouts.join(", "));
            break;

        case "KeyboardLayoutSwitched": {
            const changed = keyboardLayoutIndex !== p.idx;
            keyboardLayoutIndex = p.idx;
            if (changed && keyboardLayouts[p.idx])
                keyboardLayoutSwitched(keyboardLayouts[p.idx]);
            break;
        }

        case "WorkspacesChanged":
            workspaces = _sortWorkspaces(p.workspaces);
            break;

        case "WorkspaceActivated": {
            const target = workspaces.find(w => w.id === p.id);
            if (!target)
                break;
            workspaces = workspaces.map(w => {
                const c = Object.assign({}, w);
                if (w.output === target.output)
                    c.is_active = (w.id === p.id);
                if (p.focused)
                    c.is_focused = w.id === p.id;
                return c;
            });
            break;
        }

        case "WorkspaceActiveWindowChanged":
            workspaces = workspaces.map(w =>
                w.id === p.workspace_id ? Object.assign({}, w, { active_window_id: p.active_window_id }) : w);
            break;

        case "WorkspaceUrgencyChanged":
            workspaces = workspaces.map(w =>
                w.id === p.id ? Object.assign({}, w, { is_urgent: p.urgent }) : w);
            break;

        case "WindowsChanged":
            windows = p.windows;
            _syncFocused();
            windows.forEach(window => _keepFloating(window));
            break;

        case "WindowOpenedOrChanged": {
            const win = p.window;
            let list = windows.filter(w => w.id !== win.id);
            if (win.is_focused)
                list = list.map(w => Object.assign({}, w, { is_focused: false }));
            list.push(win);
            windows = list;
            _syncFocused();
            _keepFloating(win);
            break;
        }

        case "WindowClosed":
            windows = windows.filter(w => w.id !== p.id);
            _syncFocused();
            break;

        case "WindowLayoutsChanged": {
            const changes = new Map(p.changes);
            windows = windows.map(w => changes.has(w.id) ? Object.assign({}, w, { layout: changes.get(w.id) }) : w);
            _syncFocused();
            break;
        }

        case "WindowFocusChanged":   // p.id: число или null
            windows = windows.map(w => Object.assign({}, w, { is_focused: w.id === p.id }));
            _syncFocused();
            break;

        default:
            Logger.debug("NiriBackend", "unhandled event: " + name);
        }
    }

    Socket {
        id: sock
        path: root.socketPath

        parser: SplitParser {
            onRead: line => root._handleLine(line)
        }

        onConnectedChanged: {
            if (connected) {
                root.status = "connected";
                Logger.info("NiriBackend", "connected");
                write("\"EventStream\"\n");
                flush();
            } else if (root.socketPath !== "") {
                root.status = "disconnected";
                root.keyboardLayouts = [];
                root.keyboardLayoutIndex = -1;
                if (root._wantConnection)
                    reconnectTimer.restart();
            }
        }
    }

    Timer {
        id: reconnectTimer
        interval: 2000
        onTriggered: {
            if (root._wantConnection && !sock.connected)
                sock.connected = true;
        }
    }

    Component.onCompleted: connect()
}
