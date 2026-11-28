pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    // MYDE_DEBUG=1 quickshell -p ...
    readonly property bool debugEnabled: Quickshell.env("MYDE_DEBUG") === "1"

    function _fmt(level, source, message, context) {
        let line = "[" + level + "][" + source + "] " + message;
        if (context !== undefined)
            line += " " + JSON.stringify(context);
        return line;
    }

    function debug(source, message, context) {
        if (debugEnabled)
            console.log(_fmt("DEBUG", source, message, context));
    }
    function info(source, message, context) {
        console.log(_fmt("INFO", source, message, context));
    }
    function warning(source, message, context) {
        console.warn(_fmt("WARN", source, message, context));
    }
    function error(source, message, context) {
        console.error(_fmt("ERROR", source, message, context));
    }
}
