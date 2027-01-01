pragma Singleton
import QtQuick
import qs.core.config as Visage

QtObject {
    id: root

    readonly property var types: ["clock", "calendar", "stats", "notes", "dayprogress", "shape", "ailimits"]
    readonly property var values: Visage.Config.appearance.get("widgets.ryoku", {})
    readonly property var defaults: ({
        clock: {Anchor: "top-left", Scale: 1, Design: "digital", Accent: "palette", Seconds: false, Date: true, DateDesign: "inline", Hours24: true},
        calendar: {Anchor: "top-right", Scale: 1, Style: "paper", Weeks: 5, WeekNumbers: true, HolidayRegion: ""},
        stats: {Anchor: "bottom-left", Scale: 0.55},
        notes: {Anchor: "center-right", Scale: 1, Width: 260, Height: 180},
        dayprogress: {Anchor: "bottom-right", Scale: 1, Style: "ring", ShowDate: true},
        shape: {Anchor: "center", Scale: 1, Kind: "ring", Outline: false},
        ailimits: {Anchor: "center-left", Scale: 1}
    })

    readonly property string clockDesign: get("clockDesign")
    readonly property bool clock24h: get("clockHours24")
    readonly property bool clockSeconds: get("clockSeconds")
    readonly property string clockAccent: get("clockAccent")
    readonly property bool dateShow: get("clockDate")
    readonly property string dateDesign: get("clockDateDesign")
    readonly property string dayprogressStyle: get("dayprogressStyle")
    readonly property bool dayprogressShowDate: get("dayprogressShowDate")
    readonly property string shapeKind: get("shapeKind")
    readonly property bool shapeOutline: get("shapeOutline")

    function get(key, monitor) {
        const kind = types.find(type => key.startsWith(type));
        if (!kind)
            return undefined;
        const field = key.slice(kind.length);
        if (values[monitor]?.[kind]?.[field] !== undefined)
            return values[monitor][kind][field];
        if (field === "Enabled" && (kind === "clock" || kind === "stats"))
            return Visage.Config.desktopWidget(kind === "clock" ? "clock" : "vitals").enabled;
        if (values[kind]?.[field] !== undefined)
            return values[kind][field];
        if (field === "Enabled")
            return false;
        return defaults[kind]?.[field] ?? ({Locked: false, X: 60, Y: 70, Bg: "none", Color: "", Opacity: 1})[field];
    }

    function isForked(monitor) { return !!monitor; }
    function selectMonitor(monitor, force) {}

    function placement(monitor, kind) {
        return values[monitor]?.[kind] ?? null;
    }

    function replaceMonitorPlacements(monitor, placements) {
        if (!monitor)
            return;
        const next = Object.assign({}, values);
        if (placements)
            next[monitor] = placements;
        else
            delete next[monitor];
        Visage.Config.appearance.set("widgets.ryoku", next);
    }

    function replacePlacement(monitor, kind, value) {
        const next = Object.assign({}, values);
        const scope = Object.assign({}, next[monitor] || {});
        if (value === null)
            delete scope[kind];
        else
            scope[kind] = value;
        if (Object.keys(scope).length)
            next[monitor] = scope;
        else
            delete next[monitor];
        Visage.Config.appearance.set("widgets.ryoku", next);
    }

    function setFor(monitor, key, value) {
        if (!monitor && ["clockEnabled", "statsEnabled"].includes(key)) {
            Visage.Config.appearance.set("theme.visage." + (key === "clockEnabled" ? "desktopClock" : "desktopVitals"), value);
            return;
        }
        setManyFor(monitor, {[key]: value});
    }

    function setManyFor(monitor, patch) {
        const next = Object.assign({}, values);
        const scope = monitor ? Object.assign({}, next[monitor] || {}) : next;
        for (const key of Object.keys(patch)) {
            const kind = types.find(type => key.startsWith(type));
            if (kind) {
                const field = key.slice(kind.length);
                scope[kind] = Object.assign({}, scope[kind] || {}, {[field]: patch[key]});
            }
        }
        if (monitor)
            next[monitor] = scope;
        Visage.Config.appearance.set("widgets.ryoku", next);
    }
}
