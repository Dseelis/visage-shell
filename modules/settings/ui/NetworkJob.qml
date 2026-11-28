import QtQuick
import Quickshell
import Quickshell.Io
import qs.core.config

Scope {
    id: root

    readonly property alias running: job.running
    readonly property bool connecting: root.action === "connect"

    signal succeeded(var state)
    signal failed(string message)

    property string input: ""
    property string action: ""

    function execute(operation, identifier = "", secret = "") {
        if (job.running)
            return;
        action = operation;
        input = connecting ? JSON.stringify(secret) + "\n" : "";
        job.command = ["/usr/bin/python3", Quickshell.shellDir + "/tools/settings-services.py",
            "network", operation].concat(identifier ? [identifier] : []);
        job.running = true;
    }

    Process {
        id: job
        stdinEnabled: root.connecting
        stdout: StdioCollector { id: output }
        stderr: StdioCollector { id: errors }
        onStarted: {
            if (root.connecting) {
                write(root.input);
                root.input = "";
            }
        }
        onExited: code => {
            root.input = "";
            if (code === 0) {
                let state;
                try {
                    state = JSON.parse(output.text);
                } catch (_) {
                    root.failed(Language.text("Не удалось прочитать ответ службы настроек"));
                    return;
                }
                root.succeeded(state);
            } else {
                root.failed(Language.text(errors.text.trim() || "Не удалось подключиться к сети"));
            }
        }
    }
}
