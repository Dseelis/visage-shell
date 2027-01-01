pragma Singleton

import QtQuick
import Quickshell
import qs.core.config
import qs.core.utils

Singleton {
    id: root

    property string error: ""
    property string applied: ""
    property string applying: ""
    readonly property string desired: Theme.isDark ? "dark" : "light"
    readonly property string accentKey: desired + ":" + String(Theme.accent)
    property string accentError: ""
    property string appliedAccent: ""
    property string applyingAccent: ""
    property string applicationsError: ""
    property var qtPlatformAvailable: null
    property string appliedApplications: ""
    property string applyingApplications: ""
    readonly property string applicationTheme: JSON.stringify({
        kitty: Config.appearance.get("theme.applications.kitty", true),
        prism: Config.appearance.get("theme.applications.prism", false),
        gtk: Config.appearance.get("theme.applications.gtk", false),
        qt: Config.appearance.get("theme.applications.qt", true),
        palette: {
            background: rgbHex(Theme.background), surface: rgbHex(Theme.surface), raised: rgbHex(Theme.surfaceElevated),
            foreground: rgbHex(Theme.textPrimary), accent: rgbHex(Theme.primary), onAccent: rgbHex(Theme.onPrimary),
            error: rgbHex(Theme.error)
        }
    })

    function rgbHex(color) {
        return "#" + [color.r, color.g, color.b].map(channel => Math.round(channel * 255).toString(16).padStart(2, "0")).join("");
    }

    function syncApplications() {
        if (!Config.appearance.loaded || !Quickshell.env("NIRI_SOCKET") || applicationsJob.running
                || applicationTheme === appliedApplications)
            return;
        applicationsError = "";
        applyingApplications = applicationTheme;
        applicationsJob.start(["theme-applications", applyingApplications]);
    }

    function syncAccent() {
        if (!Config.appearance.loaded || !Quickshell.env("NIRI_SOCKET")
                || accentJob.running || accentKey === appliedAccent)
            return;
        applyingAccent = accentKey;
        accentError = "";
        accentJob.start(["window-accent", desired, String(Theme.accent)]);
    }

    function sync() {
        if (!Config.appearance.loaded || !Quickshell.env("NIRI_SOCKET") || Theme.mode === "system"
                || job.running || desired === applied)
            return;
        applying = desired;
        error = "";
        job.start(["theme", applying]);
    }

    onDesiredChanged: Qt.callLater(sync)
    Connections {
        target: Theme
        function onModeChanged() {
            root.applied = "";
            Qt.callLater(root.sync);
        }
    }
    onAccentKeyChanged: accentTimer.restart()
    onApplicationThemeChanged: applicationsTimer.restart()
    Component.onCompleted: {
        Qt.callLater(sync);
        accentTimer.restart();
        applicationsTimer.restart();
    }

    Timer {
        id: accentTimer
        interval: 180
        onTriggered: root.syncAccent()
    }

    Timer {
        id: applicationsTimer
        interval: 250
        onTriggered: root.syncApplications()
    }

    Connections {
        target: Config.appearance
        function onLoadedChanged() {
            root.sync();
            accentTimer.restart();
            applicationsTimer.restart();
        }
    }

    Timer {
        id: frameCallbackTimer
        interval: 180
        onTriggered: Quickshell.execDetached(["niri", "msg", "action", "force-send-frame-callbacks"])
    }

    DesktopSettingsJob {
        id: job
        onSucceeded: {
            root.applied = root.applying;
            Quickshell.execDetached(["niri", "msg", "action", "force-send-frame-callbacks"]);
            frameCallbackTimer.restart();
            Qt.callLater(root.sync);
        }
        onFailed: message => {
            root.error = message;
            console.warn("Visage Shell: " + message);
            if (root.desired !== root.applying)
                Qt.callLater(root.sync);
        }
    }

    DesktopSettingsJob {
        id: accentJob
        onSucceeded: {
            root.appliedAccent = root.applyingAccent;
            Qt.callLater(root.syncAccent);
        }
        onFailed: message => {
            root.accentError = message;
            console.warn("Visage Shell: " + message);
            if (root.accentKey !== root.applyingAccent)
                accentTimer.restart();
        }
    }

    DesktopSettingsJob {
        id: applicationsJob
        script: "application-theme.py"
        onSucceeded: result => {
            root.qtPlatformAvailable = result.qtPlatformAvailable;
            root.appliedApplications = root.applyingApplications;
            Qt.callLater(root.syncApplications);
        }
        onFailed: message => {
            root.applicationsError = message;
            if (root.applicationTheme !== root.applyingApplications)
                applicationsTimer.restart();
        }
    }
}
