pragma Singleton

import QtQuick
import Quickshell
import qs.core.config
import qs.core.compositor
import qs.core.utils

Singleton {
    id: root

    readonly property string output: (Quickshell.screens.find(s =>
        s.name === Config.appearance.get("monitors.primary", "")) ?? Quickshell.screens[0])?.name ?? ""
    property string sourcePath: ""
    property string sourceOutput: ""
    readonly property string path: (sourceOutput === output ? sourcePath : "")
        || Config.wallpaperFor(output, Compositor.workspaces.find(w => w.output === output && w.is_active))
    property string colorHex: ""
    property string requestedPath: ""
    property var cache: ({})

    function refresh() {
        if (!path) {
            colorHex = "";
        } else if (Object.prototype.hasOwnProperty.call(cache, path)) {
            colorHex = cache[path] || "";
        } else if (!job.running) {
            requestedPath = path;
            job.start(["wallpaper-accent", path]);
        }
    }

    function finish(result) {
        cache[requestedPath] = result;
        Qt.callLater(refresh);
    }

    Component.onCompleted: Qt.callLater(refresh)
    onPathChanged: Qt.callLater(refresh)

    DesktopSettingsJob {
        id: job
        onSucceeded: result => root.finish(typeof result === "string" ? result : "")
        onFailed: root.finish("")
    }
}
