//@ pragma IconTheme Papirus-Dark
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.core.bootstrap
import qs.core.config
import qs.core.compositor
import qs.core.services
import qs.core.theme
import qs.core.utils
import qs.modules.wallpaper
import qs.modules.bar
import qs.modules.controls
import qs.modules.settings
import "modules/settings/ui" as SettingsUi
import qs.modules.power
import qs.modules.launcher
import qs.modules.polkit
import qs.modules.screensaver
import "modules/clipboard"

ShellRoot {
    id: root

    property string activeOverlay: ""
    property string wallpaperOutput: ""
    property string overlayOutput: ""
    property string pendingSettingsPage: ""
    property var wifiAccessPoint: null
    property bool setupFirstRun: false
    property bool setupOffered: false
    property bool setupInstalling: false
    readonly property bool shouldOfferSetup: Config.appearance.useCore && Config.appearance.readSnapshot
        && Quickshell.screens.length > 0 && !setupOffered && !activeOverlay
        && !Config.appearance.get("interface.setupCompleted", false)

    onShouldOfferSetupChanged: {
        if (shouldOfferSetup)
            Qt.callLater(() => {
                if (root.shouldOfferSetup)
                    root.openSetup(true);
            });
    }

    function openSetup(firstRun) {
        if (activeOverlay === "setup")
            return;
        setupOffered = true;
        if (!setupInstalling)
            setupFirstRun = firstRun;
        activeOverlay = "setup";
    }

    onActiveOverlayChanged: {
        if (activeOverlay !== "wallpapers")
            wallpaperOutput = "";
        if (!["launcher", "controls", "wifiPassword", "widgetEditor"].includes(activeOverlay))
            overlayOutput = "";
        if (activeOverlay !== "wifiPassword")
            wifiAccessPoint = null;
        if (activeOverlay)
            PopupCoordinator.close();
    }
    readonly property var _deviceSettings: DeviceSettings
    readonly property var _easyEffects: EasyEffects
    readonly property var _usageTracker: UsageTracker
    readonly property var _idleActions: IdleActions

    readonly property var _systemTheme: SystemTheme

    function toggleOverlay(name, output) {
        overlayOutput = output || "";
        activeOverlay = (activeOverlay === name) ? "" : name;
    }

    function toggleWallpaperPicker(output) {
        if (Ryogami.togglePicker(output)) {
            activeOverlay = "";
            return;
        }
        wallpaperOutput = output || "";
        toggleOverlay("wallpapers");
    }

    function toggleWidgetEditor(output) {
        const screens = Quickshell.screens;
        const focusedOutput = Compositor.workspaces.find(workspace => workspace.is_focused)?.output;
        const preferredOutput = Config.appearance.get("monitors.primary", "");
        const screen = screens.find(item => item.name === output)
            ?? screens.find(item => item.name === focusedOutput)
            ?? screens.find(item => item.name === preferredOutput)
            ?? screens[0];
        if (!screen)
            return false;
        if (activeOverlay === "widgetEditor" && overlayOutput === screen.name) {
            activeOverlay = "";
        } else {
            overlayOutput = screen.name;
            activeOverlay = "widgetEditor";
        }
        return true;
    }

    Connections {
        target: Ryogami
        function onPickerFailed() { root.activeOverlay = "wallpapers"; }
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (root.activeOverlay === "widgetEditor" && !Quickshell.screens.some(screen => screen.name === root.overlayOutput))
                root.activeOverlay = "";
        }
    }

    function openSettings(page) {
        if (settingsLoader.item) {
            if (page && !settingsLoader.item.navigate(page))
                return false;
            pendingSettingsPage = "";
        } else {
            pendingSettingsPage = page || "";
        }
        activeOverlay = "settings";
        return true;
    }

    IpcHandler {
        target: "shell"

        function openSetup() {
            root.openSetup(false);
        }

        function toggleSettings() {
            root.toggleOverlay("settings");
        }

        function toggleShortcuts() {
            root.toggleOverlay("shortcuts");
        }

        function toggleWallpapers() {
            root.toggleWallpaperPicker("");
        }

        function toggleWidgets() {
            root.toggleWidgetEditor("");
        }

        function openSettings(page: string): bool {
            return page === "widgets" ? root.toggleWidgetEditor("") : root.openSettings(page);
        }

        function toggleCapturePrivacy() {
            capturePrivacy.start(["capture-privacy", "toggle"]);
        }

        function toggleClipboard() {
            root.toggleOverlay("clipboard");
        }

        function togglePower() {
            root.toggleOverlay("power");
        }

        function startScreensaver() {
            root.activeOverlay = "screensaver";
        }

        function toggleScreensaver() {
            root.toggleOverlay("screensaver");
        }

        function toggleLauncher() {
            root.toggleOverlay("launcher");
        }

        function openFileManager() {
            Quickshell.execDetached(["xdg-open", Quickshell.env("HOME")]);
        }

        function openBrowser() {
            Quickshell.execDetached(["python", Quickshell.shellDir + "/tools/desktop-settings.py", "browser"]);
        }

        function openTerminal() {
            const id = Config.appearance.get("defaults.terminal", "Alacritty.desktop");
            Quickshell.execDetached(["python", Quickshell.shellDir + "/tools/desktop-settings.py", "terminal", id]);
        }
    }

    DesktopSettingsJob {
        id: capturePrivacy
        script: ""
        onSucceeded: result => NotificationCenter.record({
            app: "Visage Shell",
            title: Language.text(result.enabled ? "Защита захвата включена" : "Защита захвата выключена"),
            body: "",
            time: Date.now()
        })
        onFailed: message => NotificationCenter.record({
            app: "Visage Shell", title: Language.text("Ошибка защиты захвата"),
            body: message, time: Date.now()
        })
    }

    Bootstrap {}
    Wallpaper {
        previewPath: root.activeOverlay === "wallpapers" ? wallpaperChooser.item?.previewPath ?? "" : ""
        previewOutput: wallpaperChooser.item?.outputName ?? ""
        widgetEditorOutput: root.activeOverlay === "widgetEditor" ? root.overlayOutput : ""
        suppressEditorFocus: polkit.active
        onEditorClosed: root.activeOverlay = ""
        onMenuRequested: (action, output) => {
            switch (action) {
            case "settings": root.openSettings(""); break;
            case "widgets": root.toggleWidgetEditor(output); break;
            case "wallpapers":
                root.toggleWallpaperPicker(output);
                break;
            case "launcher":
                root.overlayOutput = output;
                root.activeOverlay = "launcher";
                break;
            case "reload": Qt.callLater(() => Quickshell.reload(true)); break;
            }
        }
    }
    Bar {
        onSettingsRequested: page => root.openSettings(page)
        onOverlayRequested: (name, output) => root.toggleOverlay(name, output)
        onWifiPasswordRequested: (accessPoint, output) => {
            root.wifiAccessPoint = accessPoint;
            root.overlayOutput = output;
            root.activeOverlay = "wifiPassword";
        }
    }

    Loader {
        active: Config.appearance.get("bar.dockEnabled", false)
        sourceComponent: AmaterasuDock {
            onLauncherRequested: output => root.toggleOverlay("launcher", output)
            onSettingsRequested: root.openSettings("panel")
        }
    }

    Loader {
        active: root.activeOverlay === "controls"
        sourceComponent: ControlsDrawer {
            open: true
            preferredOutput: root.overlayOutput
            suppressFocus: polkit.active
            onCloseRequested: root.activeOverlay = ""
            onSettingsRequested: page => root.openSettings(page)
            onPowerRequested: root.activeOverlay = "power"
        }
    }
    Loader {
        active: root.activeOverlay === "wifiPassword"
        sourceComponent: SettingsUi.WifiPasswordDialog {
            open: true
            accessPoint: root.wifiAccessPoint
            preferredOutput: root.overlayOutput
            suppressFocus: polkit.active
            onCloseRequested: root.activeOverlay = ""
        }
    }

    NotificationToast {}
    VolumeOsd {}
    KeyboardOsd {}
    PictureInPictureOverlay {}

    Loader {
        id: settingsLoader
        active: root.activeOverlay === "settings"
        sourceComponent: SettingsMenu {
            open: true
            suppressFocus: polkit.active
            onWidgetEditorRequested: root.toggleWidgetEditor("")
            onSetupRequested: root.openSetup(false)
            onCloseRequested: root.activeOverlay = ""
            Component.onCompleted: {
                if (root.pendingSettingsPage) {
                    navigate(root.pendingSettingsPage);
                    root.pendingSettingsPage = "";
                }
            }
        }
    }

    Loader {
        active: root.activeOverlay === "setup" || root.setupInstalling
        sourceComponent: SetupWizard {
            firstRun: root.setupFirstRun
            open: root.activeOverlay === "setup"
            onInstallingChanged: root.setupInstalling = installing
            suppressFocus: polkit.active
            onCloseRequested: {
                if (firstRun)
                    root.activeOverlay = "";
                else
                    root.openSettings("about");
            }
        }
    }

    Loader {
        active: root.activeOverlay === "power"
        sourceComponent: PowerMenu {
            open: true
            suppressFocus: polkit.active
            onCloseRequested: root.activeOverlay = ""
            onScreensaverRequested: root.activeOverlay = "screensaver"
        }
    }

    Loader {
        active: root.activeOverlay === "screensaver"
        sourceComponent: ScreenSaver {
            onDismissed: root.activeOverlay = ""
        }
    }

    Connections {
        target: IdleActions
        function onScreensaverRequested() {
            if (root.activeOverlay === "")
                root.activeOverlay = "screensaver";
        }
    }

    Loader {
        active: root.activeOverlay === "launcher"
        sourceComponent: Launcher {
            open: true
            preferredOutput: root.overlayOutput
            suppressFocus: polkit.active
            onCloseRequested: root.activeOverlay = ""
        }
    }

    Loader {
        active: root.activeOverlay === "clipboard"
        sourceComponent: ClipboardWindow {
            open: true
            suppressFocus: polkit.active
            onCloseRequested: root.activeOverlay = ""
        }
    }

    Loader {
        active: root.activeOverlay === "shortcuts"
        sourceComponent: ShortcutOverlay {
            open: true
            suppressFocus: polkit.active
            onCloseRequested: root.activeOverlay = ""
        }
    }

    Loader {
        id: wallpaperChooser
        active: root.activeOverlay === "wallpapers"
        sourceComponent: WallpaperPicker {
            preferredOutput: root.wallpaperOutput
            open: true
            suppressFocus: polkit.active
            onCloseRequested: root.activeOverlay = ""
            onDirectoriesRequested: root.openSettings("directories")
        }
    }

    Loader {
        active: Config.appearance.get("wallpaper.winterMode", false)
            && Config.appearance.get("wallpaper.winterWindowSnow", false)
        sourceComponent: WindowSnow {}
    }

    PolkitDialog { id: polkit }
}
