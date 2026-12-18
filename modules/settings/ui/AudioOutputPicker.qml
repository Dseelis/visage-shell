import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.core.config
import qs.core.theme

ColumnLayout {
    id: root

    property bool active: visible
    signal bluetoothRequested()

    readonly property var sinks: active && Pipewire.ready
        ? Pipewire.nodes.values.filter(node => node?.isSink && !node.isStream && !!node.audio) : []
    property var portInfo: ({})
    property string portSnapshot: ""
    property string switchError: ""

    readonly property var outputs: {
        const outputs = [];
        for (const node of sinks) {
            const ports = portInfo[node.name]?.ports ?? [];
            const label = node.description || node.name;
            if (!ports.length)
                outputs.push({ node, port: "", label });
            for (const port of ports) {
                let portLabel = port.description;
                if (port.name === "analog-output-speaker")
                    portLabel = Language.text("Встроенные динамики");
                else if (port.name === "analog-output-headphones")
                    portLabel = Language.text("Проводные наушники");
                outputs.push({
                    node,
                    port: port.name,
                    label: sinks.length > 1 ? portLabel + " · " + label : portLabel
                });
            }
        }
        return outputs;
    }
    readonly property int selectedIndex: {
        const node = Pipewire.defaultAudioSink;
        const port = node ? portInfo[node.name]?.active : "";
        return outputs.findIndex(output => output.node === node && (!output.port || output.port === port));
    }

    spacing: Theme.spacing.sm
    onActiveChanged: if (active) switchError = ""

    function refreshPorts() {
        if (active && Pipewire.ready && !readPorts.running && !setPort.running)
            readPorts.running = true;
    }

    SettingText {
        text: Language.text("Устройство вывода")
        color: Theme.textPrimary
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.sm

        VisageComboBox {
            Layout.fillWidth: true
            Accessible.name: Language.text("Устройство вывода")
            enabled: count > 0 && !setPort.running
            model: root.outputs
            textRole: "label"
            currentIndex: root.selectedIndex
            displayText: root.outputs[root.selectedIndex]?.label
                ?? Language.text(count > 0 ? "Выберите устройство вывода" : "Нет устройств вывода")
            onActivated: index => {
                const output = root.outputs[index];
                // Keep the selection tied to the confirmed default and active port.
                currentIndex = Qt.binding(() => root.selectedIndex);
                if (!output)
                    return;
                root.switchError = "";
                if (output.port && output.port !== root.portInfo[output.node.name]?.active) {
                    setPort.targetNode = output.node;
                    setPort.command = ["pactl", "set-sink-port", output.node.name, output.port];
                    setPort.running = true;
                } else if (Pipewire.defaultAudioSink !== output.node) {
                    Pipewire.preferredDefaultAudioSink = output.node;
                }
            }
        }
        SettingButton {
            visible: !!Bluetooth.defaultAdapter
            symbol: "bluetooth"
            text: "Bluetooth"
            onClicked: root.bluetoothRequested()
        }
    }

    SettingText {
        Layout.fillWidth: true
        visible: !!root.switchError
        text: Language.text(root.switchError)
        color: Theme.error
    }

    PwObjectTracker { objects: root.sinks }

    Timer {
        interval: 1000
        repeat: true
        running: root.active && Pipewire.ready
        triggeredOnStart: true
        onTriggered: root.refreshPorts()
    }

    Process {
        id: readPorts
        command: ["pactl", "--format=json", "list", "sinks"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector { id: json }
        onExited: code => {
            const ports = {};
            if (code === 0) {
                try {
                    for (const sink of JSON.parse(json.text)) {
                        ports[sink.name] = {
                            active: sink.active_port,
                            ports: (sink.ports ?? [])
                                .filter(port => port.availability !== "not available" || port.name === sink.active_port)
                                .map(port => ({ name: port.name, description: port.description }))
                        };
                    }
                } catch (error) {
                    // The native PipeWire sink list is still usable without port details.
                }
            }
            const snapshot = JSON.stringify(ports);
            if (root.portSnapshot !== snapshot) {
                root.portSnapshot = snapshot;
                root.portInfo = ports;
            }
        }
    }

    Process {
        id: setPort
        property var targetNode: null
        onExited: code => {
            if (code !== 0 || !targetNode)
                root.switchError = "Не удалось переключить аудиовыход";
            else if (Pipewire.defaultAudioSink !== targetNode)
                Pipewire.preferredDefaultAudioSink = targetNode;
            targetNode = null;
            Qt.callLater(root.refreshPorts);
        }
    }
}
