pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core.config

Singleton {
    id: root

    readonly property string lidMode: Config.appearance.get("power.lidMode", "system")
    readonly property string nightMode: Config.appearance.get("display.nightMode", "off")
    readonly property string nightStart: Config.appearance.get("display.nightStart", "21:00")
    readonly property string nightEnd: Config.appearance.get("display.nightEnd", "07:00")
    readonly property int temperature: Config.appearance.get("display.temperature", 3400)

    property var state: null
    readonly property bool nightRequested: !!state?.nightRequested
    readonly property bool nightActive: !!state?.nightActive
    readonly property bool lidActive: !!state?.lidActive
    readonly property string nightError: state?.nightError || (!state && nightMode !== "off"
        ? Language.text("Служба visage-core недоступна") : "")
    readonly property string lidError: state?.lidError || (!state && lidMode !== "system"
        ? Language.text("Служба visage-core недоступна") : "")

    function validTime(value) {
        return /^(?:[01][0-9]|2[0-3]):[0-5][0-9]$/.test(value);
    }

    FileView {
        id: statusFile
        path: {
            const runtime = Quickshell.env("XDG_RUNTIME_DIR");
            return runtime && Quickshell.env("NIRI_SOCKET") ? runtime + "/visage-core.json" : "";
        }
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.state = JSON.parse(text());
            } catch (error) {
                root.state = null;
            }
        }
        onLoadFailed: root.state = null
    }
}
