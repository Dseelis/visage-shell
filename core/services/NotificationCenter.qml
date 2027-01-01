pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Services.UPower
import qs.core.utils
import qs.core.config
import qs.core.compositor

Singleton {
    id: root
    property var history: []
    property var toast: null
    property var activeNotification: null
    readonly property bool manualDnd: Config.appearance.get("notifications.dnd", false)
    readonly property bool gameDnd: Config.appearance.get("notifications.dndInGames", true)
        && Compositor.status === "connected" && (Compositor.wallpaperPlayback.focusedGame ?? false)
    readonly property bool dnd: manualDnd || gameDnd
    readonly property var mutedApps: Config.appearance.get("notifications.mutedApps", [])
    readonly property string soundName: Config.appearance.get("notifications.soundName", "message")
    readonly property alias soundPlaying: sound.running
    property string soundError: ""

    function closeToast() {
        toast = null;
        if (activeNotification) {
            activeNotification.expire();
            activeNotification = null;
        }
    }

    function removeHistory(index) {
        if (index < 0 || index >= history.length)
            return;
        const copy = history.slice();
        copy.splice(index, 1);
        history = copy;
    }

    function clearHistory() {
        history = [];
    }

    onDndChanged: if (dnd) closeToast()

    property bool warned: false
    readonly property bool lowBattery: UPower.onBattery && !!UPower.displayDevice?.isLaptopBattery
        && UPower.displayDevice.percentage <= 0.15

    DesktopSettingsJob {
        id: sound
        script: ""
        onFailed: message => root.soundError = message
    }

    function playSound() {
        if (!sound.running) {
            soundError = "";
            sound.start(["notification-sound", soundName]);
        }
    }

    function appHandlesSound(item) {
        return [item.app, item.desktopEntry].some(value => {
            const id = String(value ?? "").trim().toLowerCase().replace(/\.desktop$/, "");
            return /^(telegram( ?desktop|-desktop)?|org\.telegram(\.desktop)?|(?:com\.discordapp\.)?discord(?:[ -]?(?:ptb|canary))?)$/.test(id);
        });
    }

    function record(item) {
        history = [item].concat(history).slice(0, 100);
        if (dnd || mutedApps.includes(item.app))
            return false;
        closeToast();
        toast = item;
        timeout.restart();
        if (Config.appearance.get("notifications.sound", false) && !appHandlesSound(item))
            playSound();
        return true;
    }

    onLowBatteryChanged: {
        if (lowBattery && !warned) {
            warned = true;
            record({app: "Visage Shell", title: Language.text("Низкий заряд аккумулятора"),
                body: Math.round(UPower.displayDevice.percentage * 100) + "%", time: Date.now()});
        } else if (!lowBattery && (!UPower.onBattery || (UPower.displayDevice?.percentage ?? 0) > 0.20)) {
            warned = false;
        }
    }

    NotificationServer {
        keepOnReload: true
        bodySupported: true
        onNotification: notification => {
            const rawImage = notification.image || (notification.hints ? (notification.hints["image-path"] || notification.hints["image_path"] || "") : "");
            const img = rawImage ? String(rawImage) : "";
            const imageSource = img && !img.includes("://") && img.startsWith("/") ? "file://" + img : img;
            const item = { app: notification.appName, desktopEntry: notification.desktopEntry, title: notification.summary,
                body: notification.body, image: imageSource, time: Date.now() };
            notification.tracked = true;
            if (root.record(item))
                root.activeNotification = notification;
            else
                notification.expire();
        }
    }

    Timer {
        id: timeout
        interval: Config.appearance.get("notifications.timeout", 5) * 1000
        onTriggered: root.closeToast()
    }
}
