pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core.compositor
import qs.core.config
import qs.core.theme

Singleton {
    id: root

    readonly property string installedBundle: Quickshell.shellPath("ryogami")
    readonly property string bundle: installedSchema.loaded ? installedBundle : (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/my-de/ryogami-local"
    FileView {
        id: installedSchema
        path: root.installedBundle + "/schema.json"
        printErrors: false
        blockLoading: true
    }
    readonly property string localState: Config.dir + "/ryogami"
    property string executable: ""
    property bool localAvailable: false
    readonly property bool nativeAvailable: executable !== ""
    readonly property bool available: nativeAvailable || localAvailable
    property bool closing: false
    property string outputOverride: ""
    property var localFrame: ({})
    property var savedState: ({})
    readonly property real resumeDelay: savedState.settings?.["playback.resumeDelay"] ?? 1
    signal pickerFailed()

    function shouldPause(output) {
        const context = Compositor.wallpaperPlayback;
        const settings = savedState.settings;
        if (context.gameMode && (settings?.["playback.gameMode"] ?? true))
            return true;
        if (!(settings?.["playback.fullscreen"] ?? true))
            return false;
        const outputs = context.fullscreenOutputs ?? [];
        return settings?.["playback.fullscreenScope"] === "display" ? outputs.includes(output) : outputs.length > 0;
    }

    function frameFor(output, workspace, includePreview = true) {
        const frame = localFrame.outputs?.[output] ?? localFrame.default;
        if (includePreview && localPicker.running && frame?.preview && frame.path)
            return frame;
        const workspaceKey = workspace?.name || String(workspace?.id ?? "");
        const path = savedState.applied?.workspaces?.[output]?.[workspaceKey]
            || savedState.applied?.outputs?.[output] || savedState.applied?.default || "";
        if (!path)
            return null;
        if (frame?.path === path && !frame.preview)
            return frame;
        const video = savedState.videos?.[path];
        return video ? {path: path, videoPath: path, posterPath: video.posterPath} : {path: path};
    }

    function togglePicker(output) {
        if (localAvailable) {
            if (localPicker.running) {
                closing = true;
                localPicker.running = false;
            } else {
                outputOverride = output || "";
                localFrame = {};
                closing = false;
                localPicker.running = true;
            }
        } else if (nativeAvailable) {
            if (!launch.running)
                launch.running = true;
        } else {
            return false;
        }
        return true;
    }

    function readObject(file) {
        try {
            return JSON.parse(file.text());
        } catch (_) {
            return {};
        }
    }

    FileView {
        id: previewFile
        path: root.localAvailable ? root.localState + "/wallpaper.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.localFrame = root.readObject(previewFile)
    }

    FileView {
        id: savedFile
        path: root.localAvailable ? root.localState + "/state.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.savedState = root.readObject(savedFile)
    }

    Process {
        running: true
        command: ["sh", "-c", "test -r /usr/lib/qt6/qml/Ryoku/Ryogami/qmldir && test -r /usr/share/ryogami/shell.qml && command -v ryogami && systemctl --user cat ryogami.service >/dev/null 2>&1"]
        stdout: StdioCollector { id: path }
        onExited: code => root.executable = code === 0 ? path.text.trim() : ""
    }

    Process {
        running: true
        command: ["sh", "-c", "umask 077; test -s \"$1/shell.qml\" && test -s \"$1/schema.json\" && test -s \"$1/qml/Ryoku/Ryogami/libvisage_ryogami.so\" && mkdir -p \"$2\" && touch \"$2/state.json\" \"$2/wallpaper.json\"", "ryogami-local", root.bundle, root.localState]
        onExited: code => root.localAvailable = code === 0
    }

    Process {
        id: launch
        command: ["sh", "-c", "systemctl --user start ryogami.service && exec \"$1\" wallpaper ui", "ryogami", root.executable]
        onExited: code => {
            if (code !== 0)
                root.pickerFailed();
        }
    }

    Process {
        id: localPicker
        command: ["quickshell", "-p", root.bundle + "/shell.qml"]
        environment: ({
            QML_IMPORT_PATH: [root.bundle + "/qml", Quickshell.env("QML_IMPORT_PATH")].filter(Boolean).join(":"),
            RYOGAMI_START_VISIBLE: "1",
            VISAGE_RYOGAMI_BACKEND: Quickshell.shellPath("tools/ryogami-local.py"),
            VISAGE_RYOGAMI_SCHEMA: root.bundle + "/schema.json",
            VISAGE_RYOGAMI_STATE: root.localState,
            VISAGE_RYOGAMI_CONTEXT: JSON.stringify({
                wallpaper: Config.appearance.get("wallpaper", {}),
                outputs: Quickshell.screens.map(screen => ({name: screen.name, width: screen.width, height: screen.height})),
                workspaces: Compositor.workspaces.map(workspace => ({
                    id: String(workspace.id), name: workspace.name || "", output: workspace.output, active: workspace.is_active
                })),
                focused: root.outputOverride || Compositor.workspaces.find(workspace => workspace.is_focused)?.output || ""
            })
        })
        stderr: StdioCollector { id: errors }
        onExited: code => {
            previewFile.reload();
            savedFile.reload();
            if (!root.closing && (code !== 0 || /Failed to load configuration|Quickshell (?:has )?crashed/.test(errors.text))) {
                console.warn("Ryogami: " + errors.text.trim());
                root.pickerFailed();
            }
        }
    }
}
