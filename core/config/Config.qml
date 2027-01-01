pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core.utils
import "BarAppearance.js" as BarAppearance

Singleton {
    id: root

    readonly property string version: releaseVersion.text().trim()

    FileView {
        id: releaseVersion
        path: Quickshell.shellPath("VERSION")
        blockLoading: true
    }

    readonly property string dir: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const base = xdg ? xdg : Quickshell.env("HOME") + "/.config";
        return base + "/my-de";
    }

    readonly property string defaultLanguage: {
        const locale = Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES")
            || Quickshell.env("LANGUAGE") || Quickshell.env("LANG") || Qt.locale().name;
        const code = locale.toLowerCase().split(/[-_.@:]/)[0];
        return ["ru", "uk"].includes(code) ? code : "en";
    }

    property bool dirReady: false

    property alias appearance: appearanceStore

    readonly property var defaultBarItems: ["launcher", "workspaces", "codex", "clock",
        "tray", "wifi", "battery", "bluetooth", "brightness", "volume", "controls"]

    readonly property var defaultControlSections: ["header", "sliders", "toggles", "media", "calendar", "notifications"]
    readonly property var defaultControlToggles: ["wifi", "bluetooth", "dnd", "theme", "microphone", "screen"]

    readonly property bool splitClock: appearance.get("bar.splitClock", false)
    readonly property var barItems: {
        const items = appearance.get("bar.items", defaultBarItems).slice();
        if (!appearance.get("bar.layoutIncludesShell", false)) {
            const missing = ["controls", "launcher"].filter(item => !items.includes(item));
            items.unshift(...missing);
        }
        if (!splitClock || !items.includes("clock")) {
            const date = items.indexOf("date");
            if (date >= 0)
                items.splice(date, 1);
        }
        if (!appearance.get("bar.customLayout", false) && !items.includes("tray"))
            items.splice(items.includes("clock") ? items.indexOf("clock") : items.length, 0, "tray");
        if (splitClock && items.includes("clock") && !items.includes("date"))
            items.splice(items.indexOf("clock") + 1, 0, "date");
        return items;
    }

    readonly property var barZones: appearance.get("bar.zones", {})
    function barZone(item) {
        if (["windowTitle", "launcher", "workspaces", "codex"].includes(item))
            return barZones[item] ?? "left";
        if (["systemMonitor", "media", "clock"].includes(item))
            return barZones[item] ?? "center";
        return barZones[item] ?? (item === "date" ? barZone("clock") : "right");
    }

    function setBarLayout(layout) {
        const bar = appearance.get("bar", {});
        const zones = Object.assign({}, bar.zones || {});
        const items = [];
        for (const name of ["left", "center", "right"]) {
            for (const id of layout[name]) {
                items.push(id);
                zones[id] = name;
            }
        }
        appearance.set("bar", Object.assign({}, bar, {items: items, zones: zones, customLayout: true, layoutIncludesShell: true}));
    }

    readonly property string desktopStyle: "visage"

    function desktopWidget(id) {
        const data = Object.assign({}, appearance.get("widgets.desktop." + desktopStyle + "." + id, {}));
        data.enabled = appearance.get("theme.visage." + (id === "clock" ? "desktopClock" : "desktopVitals"), true);
        return data;
    }

    function writeDesktopWidget(id, values) {
        const data = Object.assign({}, values);
        appearance.set("theme.visage." + (id === "clock" ? "desktopClock" : "desktopVitals"), data.enabled);
        delete data.enabled;
        appearance.set("widgets.desktop." + desktopStyle + "." + id, data);
    }

    function wallpaperWorkspaceKey(output, workspace) {
        return workspace.name ? JSON.stringify(["name", workspace.name]) : JSON.stringify([output, workspace.idx]);
    }

    function wallpaperSelection(target, output, workspace) {
        const targets = appearance.get("wallpaper.targets", {});
        if (target === "workspace" && workspace)
            return targets.workspaces?.[wallpaperWorkspaceKey(output, workspace)] ?? "";
        if (target === "output")
            return targets.outputs?.[output] ?? "";
        return appearance.get("wallpaper.path", "");
    }

    function wallpaperFor(output, workspace) {
        return (workspace ? wallpaperSelection("workspace", output, workspace) : "")
            || wallpaperSelection("output", output, null) || wallpaperSelection("all", "", null);
    }

    function setWallpaper(target, path, output, workspace) {
        if (target === "all") {
            appearance.set("wallpaper.path", path);
            return;
        }
        if (!output || (target !== "output" && (target !== "workspace" || !workspace)))
            return;
        const targets = appearance.get("wallpaper.targets", {});
        const section = target === "output" ? "outputs" : "workspaces";
        const key = target === "output" ? output : wallpaperWorkspaceKey(output, workspace);
        const entries = Object.assign({}, targets[section] || {});
        if (path)
            entries[key] = path;
        else
            delete entries[key];
        appearance.set("wallpaper.targets", Object.assign({}, targets, {[section]: entries}));
    }

    Process {
        command: ["mkdir", "-p", root.dir + "/modules"]
        running: true
        onExited: root.dirReady = true
    }

    function normalizeAppearance(value) {
        const theme = value?.theme;
        if (!theme || (!theme.amaterasu && theme.style !== "amaterasu"))
            return value;

        const nextTheme = Object.assign({}, theme);
        if (theme.amaterasu) {
            nextTheme.visage = Object.assign({}, theme.amaterasu, theme.visage);
            delete nextTheme.amaterasu;
        }
        if (nextTheme.style === "amaterasu")
            nextTheme.style = "visage";
        return Object.assign({}, value, {theme: nextTheme});
    }

    ConfigStore {
        id: appearanceStore
        name: "appearance"
        normalize: root.normalizeAppearance
        dir: root.dirReady ? root.dir : ""
        defaults: ({
            theme: {
                mode: "dark",
                accentMode: "wallpaper",
                accent: "#B6534E",
                applications: { kitty: true, prism: false, gtk: false, qt: true },
                visage: {
                    name: "", hero: "", overviewVitals: true,
                    desktopClock: true, desktopVitals: true, wallpaperPreview: false
                }
            },
            interface: { language: root.defaultLanguage },
            typography: {
                family: "Inter",
                mono: "JetBrains Mono",
                scale: 1
            },
            motion: {
                reduced: false,
                factor: 1
            },
            visual: { radius: 1, opacity: 1, borderWidth: 1, blur: true },
            idle: { lock: 0, displayOff: 0, suspend: 0, screensaver: 0, effect: "random", palette: "accent", art: "" },
            launcher: { pinned: [] },
            notifications: { dnd: false, dndInGames: true, timeout: 5, sound: false, soundName: "message" },
            audio: { equalizerEnabled: false, equalizerBands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
            clipboard: { privateMode: true, limit: 30, days: 7 },
            power: { lidMode: "system" },
            display: { nightMode: "off", nightStart: "21:00", nightEnd: "07:00", temperature: 3400 },
            wallpaper: {
                directory: "",
                path: "",
                fit: "cover",
                ryokuTransition: "random",
                winterMode: false,
                winterDrift: false,
                winterDriftHeight: 28,
                winterIntensity: 45,
                winterWindowSnow: false
            },
            bar: Object.assign({}, BarAppearance.defaultSettings, {
                items: root.defaultBarItems,
                lyricsEnabled: false,
                cpuCatEnabled: false,
                workspaceKanji: false,
                lyricsZone: "left",
                dockEnabled: false,
                dockSize: 42,
                dockSide: "bottom",
                dockAlignment: "center"
            }),
            defaults: {
                fileManager: "io.github.lgse.Strata.desktop",
                browser: "zen.desktop",
                terminal: "Alacritty.desktop"
            },
            controls: {
                sections: defaultControlSections.slice(),
                hidden: [],
                toggles: defaultControlToggles.slice(),
                blockInGames: true,
                notificationLimit: 15
            },
            windows: {
                rules: []
            }
        })
    }
}
