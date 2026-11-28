import QtQuick
import Quickshell
import Quickshell.Io
import qs.core.config

Scope {
    id: root

    property string script: "desktop-settings.py"
    readonly property bool running: request.length > 0 || !!local.running
    property string request: ""
    signal succeeded(var result)
    signal failed(string message)

    function start(args) {
        if (running)
            return;
        // Run actions needing active-session authorization from the shell.
        if (["charge", "brightness", "power-profiles", "cursor-theme", "theme-applications", "fastfetch", "visage-store", "easy-effects"].includes(args[0])
                || (!Quickshell.env("NIRI_SOCKET") && script !== "")) {
            local.command = ["/usr/bin/python3", Quickshell.shellDir + "/tools/" + script].concat(args);
            local.running = true;
        } else {
            request = JSON.stringify({version: 1, method: args[0], args: args.slice(1)}) + "\n";
            timeout.restart();
            socket.connected = true;
        }
    }

    function finishError(message) {
        timeout.stop();
        request = "";
        socket.connected = false;
        failed(Language.text(message));
    }

    Socket {
        id: socket
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/visage-core.sock"
        onConnectionStateChanged: {
            if (connected && root.request) {
                write(root.request);
                flush();
            }
        }
        onError: {
            // Disconnect after QLocalSocket has finished dispatching its error.
            const pending = root.request;
            if (pending)
                Qt.callLater(() => {
                    if (root.request === pending)
                        root.finishError("Служба visage-core недоступна");
                });
        }
        parser: SplitParser {
            onRead: line => {
                let reply;
                try {
                    reply = JSON.parse(line);
                } catch (error) {
                    root.finishError("Не удалось прочитать ответ службы настроек");
                    return;
                }
                if (reply.error) {
                    root.finishError(reply.error);
                } else {
                    timeout.stop();
                    root.request = "";
                    socket.connected = false;
                    root.succeeded(reply.result);
                }
            }
        }
    }

    Timer {
        id: timeout
        interval: 45000
        onTriggered: root.finishError("Служба visage-core недоступна")
    }

    Process {
        id: local
        stdout: StdioCollector { id: output }
        stderr: StdioCollector { id: errors }
        onExited: code => {
            if (code !== 0) {
                root.failed(errors.text.trim() ? Language.text(errors.text.trim()) : Language.text("Код ошибки ") + code);
                return;
            }
            try {
                root.succeeded(JSON.parse(output.text));
            } catch (error) {
                root.failed(Language.text("Не удалось прочитать ответ службы настроек"));
            }
        }
    }
}
