pragma Singleton

import QtQuick
import Quickshell
import qs.core.utils

Singleton {
    id: root

    readonly property int percent: desired >= 0 ? desired : confirmed
    readonly property bool busy: job.running || desired >= 0
    property string error: ""

    property int confirmed: -1
    property int desired: -1
    property int sent: -1

    Component.onCompleted: refresh()

    function refresh() {
        if (!busy)
            job.start(["brightness"]);
    }

    function setPercent(value) {
        if (percent < 0)
            return;
        const next = Math.max(1, Math.min(100, Math.round(value)));
        if (next === percent)
            return;
        desired = next;
        error = "";
        writeDelay.restart();
    }

    function writePending() {
        if (job.running || desired < 0)
            return;
        sent = desired;
        job.start(["brightness", String(sent)]);
    }

    function finish() {
        if (desired === sent)
            desired = -1;
        sent = -1;
        if (desired >= 0)
            writeDelay.restart();
    }

    Timer {
        interval: 1500
        repeat: true
        running: true
        onTriggered: root.refresh()
    }

    Timer {
        id: writeDelay
        interval: 65
        onTriggered: root.writePending()
    }

    DesktopSettingsJob {
        id: job
        script: "power-display.py"
        onSucceeded: result => {
            root.confirmed = result.percent ?? -1;
            if (root.sent >= 0)
                root.error = "";
            root.finish();
        }
        onFailed: message => {
            root.error = message;
            root.finish();
        }
    }
}
