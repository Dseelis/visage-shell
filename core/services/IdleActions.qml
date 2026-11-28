pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core.config
import qs.core.utils

Singleton {
    id: root
    readonly property var config: Config.appearance.get("idle", {})
    property bool turnedOff: false
    signal screensaverRequested()

    DesktopSettingsJob { id: lockJob; script: "" }
    DesktopSettingsJob { id: suspendJob; script: "" }
    DesktopSettingsJob { id: displayJob; script: "" }

    IdleMonitor {
        enabled: (root.config.screensaver ?? 0) > 0
        timeout: (root.config.screensaver ?? 0) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) root.screensaverRequested()
    }
    IdleMonitor {
        enabled: (root.config.lock ?? 0) > 0
        timeout: (root.config.lock ?? 0) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) lockJob.start(["idle", "lock"])
    }
    IdleMonitor {
        enabled: (root.config.suspend ?? 0) > 0
        timeout: (root.config.suspend ?? 0) * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) suspendJob.start(["idle", "suspend"])
    }
    IdleMonitor {
        enabled: (root.config.displayOff ?? 0) > 0
        timeout: (root.config.displayOff ?? 0) * 60
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle || root.turnedOff) {
                root.turnedOff = isIdle;
                displayJob.start(["idle", isIdle ? "display-off" : "display-on"]);
            }
        }
    }
}
