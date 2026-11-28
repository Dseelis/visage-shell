pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core.config

Singleton {
    id: root
    property var clients: []
    property var previous: null
    property var latest: null
    property var cpuHistory: []
    property var memoryHistory: []
    property var networkDownHistory: []
    property var networkUpHistory: []

    function watch(client, active) {
        if (active && !clients.includes(client))
            clients = clients.concat(client);
        else if (!active && clients.includes(client))
            clients = clients.filter(item => item !== client);
    }

    function record(sample) {
        if (!clients.length)
            return;
        const last = previous;
        const result = Object.assign({}, sample, {cpu: null, down: null, up: null});
        if (last) {
            const ticks = sample.cpuTotal - last.cpuTotal;
            const busy = sample.cpuBusy - last.cpuBusy;
            if (ticks > 0 && busy >= 0)
                result.cpu = Math.round(Math.min(100, busy * 100 / ticks));
            const elapsed = sample.time - last.time;
            if (elapsed > 0) {
                let down = 0, up = 0;
                let valid = false;
                for (const [name, counters] of Object.entries(sample.traffic)) {
                    const before = last.traffic[name];
                    if (before && counters[0] >= before[0] && counters[1] >= before[1]) {
                        down += counters[0] - before[0];
                        up += counters[1] - before[1];
                        valid = true;
                    }
                }
                if (valid) {
                    result.down = down / elapsed;
                    result.up = up / elapsed;
                }
            }
        }
        previous = sample;
        latest = result;
        if (result.cpu !== null)
            cpuHistory = cpuHistory.concat(result.cpu).slice(-30);
        memoryHistory = memoryHistory.concat(result.memory).slice(-30);
        if (result.down !== null) {
            networkDownHistory = networkDownHistory.concat(result.down).slice(-30);
            networkUpHistory = networkUpHistory.concat(result.up).slice(-30);
        }
    }

    function speed(bytes) {
        if (bytes === null || bytes === undefined)
            return "—";
        const units = ["B/s", "KiB/s", "MiB/s", "GiB/s"];
        let unit = 0;
        while (bytes >= 1024 && unit < units.length - 1) {
            bytes /= 1024;
            unit++;
        }
        return bytes.toLocaleString(Qt.locale(Language.code), "f", unit ? 1 : 0) + " " + units[unit];
    }

    function uptime(seconds) {
        if (seconds === null || seconds === undefined)
            return "—";
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor(seconds / 60) % 60;
        return hours + Language.text(" ч ") + minutes + Language.text(" мин");
    }

    Timer {
        interval: 2000
        running: root.clients.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!probe.running) probe.running = true
    }

    onClientsChanged: {
        if (!clients.length) {
            previous = null;
            latest = null;
            cpuHistory = [];
            memoryHistory = [];
            networkDownHistory = [];
            networkUpHistory = [];
        }
    }

    Process {
        id: probe
        command: ["/usr/bin/python3", Quickshell.shellDir + "/tools/system-vitals.py"]
        stdout: StdioCollector { id: output }
        onExited: code => {
            if (code !== 0)
                return;
            try {
                root.record(JSON.parse(output.text));
            } catch (error) {
                console.warn("Visage system vitals: " + error);
            }
        }
    }
}
