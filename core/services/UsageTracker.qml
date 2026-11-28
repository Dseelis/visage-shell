pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core.config
import qs.core.compositor
import qs.core.utils

Singleton {
    id: root

    readonly property string filePath: Config.dirReady ? (Config.dir + "/usage.json") : ""
    property var _days: ({})
    property int _ticksSinceSave: 0
    property int revision: 0

    function _dateKey(offsetDays) {
        const d = new Date();
        d.setDate(d.getDate() + offsetDays);
        const y = d.getFullYear();
        const m = String(d.getMonth() + 1).padStart(2, "0");
        const day = String(d.getDate()).padStart(2, "0");
        return y + "-" + m + "-" + day;
    }

    readonly property string todayKey: { revision; return _dateKey(0); }
    readonly property string yesterdayKey: { revision; return _dateKey(-1); }
    readonly property var history: { revision; return Array.from({length: 30}, (_, i) => _dateKey(-i)); }

    function _appsForDay(key) {
        const map = _days[key] || {};
        const list = [];
        for (const appId in map) {
            if (map[appId] > 0)
                list.push({ appId: appId, seconds: map[appId] });
        }
        list.sort((a, b) => b.seconds - a.seconds);
        return list;
    }

    function _totalForDay(key) {
        const map = _days[key] || {};
        let sum = 0;
        for (const appId in map)
            sum += map[appId];
        return sum;
    }

    readonly property var todayApps: { revision; return _appsForDay(todayKey); }
    readonly property var yesterdayApps: { revision; return _appsForDay(yesterdayKey); }
    readonly property int todayTotal: { revision; return _totalForDay(todayKey); }
    readonly property int yesterdayTotal: { revision; return _totalForDay(yesterdayKey); }

    function formatDuration(sec) {
        const s = Math.max(0, Math.floor(sec));
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        if (h > 0)
            return h + Language.text(" ч ") + m + Language.text(" мин");
        if (m > 0)
            return m + Language.text(" мин");
        return s + Language.text(" сек");
    }

    function _pruneOldDays(daysObj) {
        const keep = {};
        const t = _dateKey(0);
        const y = _dateKey(-1);
        for (let i = 0; i < 30; i++) {
            const k = _dateKey(-i);
            if (daysObj[k])
                keep[k] = daysObj[k];
        }
        if (!keep[t] && daysObj[t]) keep[t] = daysObj[t];
        if (!keep[y] && daysObj[y]) keep[y] = daysObj[y];
        return keep;
    }

    function _save() {
        if (!filePath)
            return;
        store.setText(JSON.stringify({ days: _pruneOldDays(_days) }, null, 2));
    }

    FileView {
        id: store
        path: root.filePath
        watchChanges: false
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                if (parsed && parsed.days) {
                    root._days = root._pruneOldDays(parsed.days);
                    root.revision++;
                }
            } catch (e) {
                Logger.warning("UsageTracker", "failed to parse usage.json: " + e);
            }
        }
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                root._save();
        }
    }

    IdleMonitor { id: inactivity; timeout: 60; respectInhibitors: true }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            const win = Compositor.focusedWindow;
            if (!win || !win.app_id || inactivity.isIdle || IdleActions.turnedOff) {
                root.revision++;
                return;
            }
            const key = root._dateKey(0);
            if (!root._days[key])
                root._days[key] = {};
            const app = String(win.app_id);
            root._days[key][app] = (root._days[key][app] || 0) + 5;
            root.revision++;

            root._ticksSinceSave++;
            if (root._ticksSinceSave >= 6) {
                root._ticksSinceSave = 0;
                root._save();
            }
        }
    }
}
