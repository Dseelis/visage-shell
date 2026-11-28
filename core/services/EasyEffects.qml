pragma Singleton
import QtQuick
import Quickshell
import qs.core.config
import qs.core.utils

Singleton {
    id: root

    readonly property bool enabled: Config.appearance.get("audio.equalizerEnabled", false)
    readonly property var bands: Config.appearance.get("audio.equalizerBands", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    readonly property alias busy: job.running
    property bool available: false
    property bool processing: false
    property string error: ""
    property string action: ""
    property string pending: ""
    property var applyingBands: []
    signal applied()

    function execute(operation, argument) {
        if (job.running) {
            if (operation === "start" || operation === "stop" || operation === "sync-off")
                pending = operation;
            return;
        }
        action = operation;
        error = "";
        job.start(["easy-effects", operation].concat(argument === undefined ? [] : [argument]));
    }

    function check() {
        if (action === "")
            execute(enabled ? "start" : "sync-off");
        else if (!busy)
            execute("status");
    }

    function apply(values) {
        applyingBands = values.slice();
        execute("apply", JSON.stringify(applyingBands));
    }

    function open() {
        if (enabled && available)
            execute("open");
    }

    function proceed() {
        if (pending) {
            const next = pending;
            pending = "";
            Qt.callLater(() => execute(next));
        }
    }

    onEnabledChanged: if (Config.appearance.loaded) execute(enabled ? "start" : "stop")
    Component.onCompleted: if (Config.appearance.loaded) check()

    Connections {
        target: Config.appearance
        function onLoadedChanged() {
            if (Config.appearance.loaded)
                root.check();
        }
    }

    DesktopSettingsJob {
        id: job
        script: "easy-effects.py"
        onSucceeded: result => {
            root.available = result.available;
            root.processing = result.processing;
            if (root.action === "apply") {
                Config.appearance.set("audio.equalizerBands", root.applyingBands);
                root.applied();
            }
            root.proceed();
        }
        onFailed: message => {
            root.error = message;
            root.proceed();
        }
    }
}
