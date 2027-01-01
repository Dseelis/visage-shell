import QtQuick
import Quickshell
import Quickshell.Io
import qs.core.utils

Scope {
    id: root

    required property string name   // имя файла без .json
    required property string dir    // пустая строка = ещё не готово
    property var defaults: ({})
    property var normalize: value => value

    property var data: ({})
    property bool loaded: false
    property bool readSnapshot: false

    signal changed(string path)

    property string _lastWritten: ""
    property var pending: ({})
    property var inFlight: ({})
    property string errorMessage: ""
    property int loadRetries: 0
    readonly property bool useCore: !!Quickshell.env("NIRI_SOCKET")

    // ---------- public ----------

    function get(path, fallback) {
        let cur = data;
        for (const key of path.split(".")) {
            if (cur === null || typeof cur !== "object" || !(key in cur))
                return fallback;
            cur = cur[key];
        }
        return cur === undefined ? fallback : cur;
    }

    function set(path, value) {
        data = _setValue(_clone(data), path, value);
        pending = Object.assign({}, pending, {[path]: value});
        changed(path);
        saveTimer.restart();
    }

    function _setValue(next, path, value) {
        const keys = path.split(".");
        let cur = next;
        for (let i = 0; i < keys.length - 1; i++) {
            if (!_isObj(cur[keys[i]]))
                cur[keys[i]] = {};
            cur = cur[keys[i]];
        }
        cur[keys[keys.length - 1]] = value;
        return next;
    }

    function reset(path) {
        let cur = defaults;
        for (const key of path.split(".")) {
            if (!_isObj(cur) || !(key in cur)) { cur = undefined; break; }
            cur = cur[key];
        }
        if (cur !== undefined)
            set(path, _clone(cur));
    }

    function reload() {
        file.reload();
    }

    function save() {
        saveTimer.stop();
        if (useCore) {
            if (writer.running || !Object.keys(pending).length)
                return;
            inFlight = pending;
            pending = {};
            writer.start(["config.patch", JSON.stringify(inFlight)]);
            return;
        }
        pending = {};
        const text = JSON.stringify(data, null, 2) + "\n";
        _lastWritten = text;
        file.setText(text);
    }

    // ---------- internals ----------

    function _clone(v) { return JSON.parse(JSON.stringify(v)); }
    function _isObj(v) { return v !== null && typeof v === "object" && !Array.isArray(v); }

    function _merge(base, over) {
        const out = _clone(base);
        if (!_isObj(over))
            return out;
        for (const k of Object.keys(over))
            out[k] = (_isObj(out[k]) && _isObj(over[k])) ? _merge(out[k], over[k]) : over[k];
        return out;
    }

    function _onText(text) {
        if (text === _lastWritten)   // это эхо нашей же записи
            return;
        try {
            _receive(JSON.parse(text));
            loadRetries = 0;
            loaded = true;
            readSnapshot = true;
            changed("");
            Logger.debug("Config", name + ".json loaded");
        } catch (e) {
            Logger.error("Config", name + ".json: invalid JSON, keeping previous state: " + e);
            loaded = true;
        }
    }

    function _onLoadFailed(error) {
        if (error === FileViewError.FileNotFound) {
            data = _clone(defaults);
            loaded = true;
            if (!useCore)
                save();
            else if (loadRetries++ < 20)
                retryLoad.restart();
        } else {
            Logger.error("Config", name + ".json load failed: " + error);
        }
    }

    function _receive(value) {
        const next = _merge(defaults, normalize(value));
        for (const patches of [inFlight, pending]) {
            for (const key of Object.keys(patches))
                _setValue(next, key, patches[key]);
        }
        data = next;
    }

    DesktopSettingsJob {
        id: writer
        script: ""
        onSucceeded: result => {
            root.inFlight = {};
            root.errorMessage = "";
            root._receive(result);
            if (Object.keys(root.pending).length)
                saveTimer.restart();
        }
        onFailed: message => {
            root.pending = Object.assign({}, root.inFlight, root.pending);
            root.inFlight = {};
            root.errorMessage = message;
        }
    }

    Component.onCompleted: data = _clone(defaults)

    Timer {
        id: saveTimer
        interval: 300
        onTriggered: root.save()
    }

    Timer {
        id: retryLoad
        interval: 250
        onTriggered: file.reload()
    }

    FileView {
        id: file
        path: root.useCore ? Quickshell.env("XDG_RUNTIME_DIR") + "/visage-settings.json"
            : root.dir !== "" ? root.dir + "/" + root.name + ".json" : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root._onText(text())
        onLoadFailed: error => root._onLoadFailed(error)
    }
}
