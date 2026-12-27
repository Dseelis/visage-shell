pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.core.config as Visage
import "../Singletons"

// Desktop widget showing remaining rate limits and today's token usage
// for Codex and Claude. Codex free monthly limits are hidden from the
// top bar and inspected here instead.
Item {
    id: root

    property real underL: Scheme.wallLstar
    property string inkColorA: ""
    property real s: 1
    property bool active: true

    readonly property color ink: Theme.inkOn2(root.underL, root.inkColorA)
    readonly property color inkDim: Theme.inkDimOn2(root.underL, root.inkColorA)
    readonly property color accent: Theme.accentOn2(root.underL, root.inkColorA)
    readonly property color warn: "#e8a55a"

    property var states: ({
        codex: { data: null, error: false },
        claude: { data: null, error: false }
    })

    readonly property var providers: [
        { id: "codex", name: "Codex" },
        { id: "claude", name: "Claude" }
    ]

    implicitWidth: Math.round(300 * root.s)
    implicitHeight: Math.round(cardContent.implicitHeight + 36 * root.s)

    function windowLabel(minutes) {
        if (minutes >= 43200)
            return Visage.Language.text("30 дней");
        if (minutes === 10080)
            return Visage.Language.text("7 дней");
        if (minutes >= 1440)
            return Math.round(minutes / 1440) + Visage.Language.text(" дн.");
        return Math.round(minutes / 60) + Visage.Language.text(" ч");
    }

    function formatTokens(value) {
        const n = Number(value || 0);
        if (n >= 1000000)
            return (n / 1000000).toFixed(1) + "M";
        if (n >= 1000)
            return (n / 1000).toFixed(1) + "K";
        return String(Math.round(n));
    }

    function formatReset(epochSeconds) {
        if (!epochSeconds)
            return "";
        const d = new Date(epochSeconds * 1000);
        const now = new Date();
        const pad = v => String(v).padStart(2, "0");
        const timeStr = pad(d.getHours()) + ":" + pad(d.getMinutes());
        if (d.toDateString() === now.toDateString())
            return timeStr;
        return pad(d.getDate()) + "." + pad(d.getMonth() + 1) + " " + timeStr;
    }

    function setProviderState(providerId, data, error) {
        const next = Object.assign({}, root.states);
        next[providerId] = { data: data, error: error };
        root.states = next;
    }

    function refreshAll() {
        if (!codexProc.running)
            codexProc.running = true;
        if (!claudeProc.running)
            claudeProc.running = true;
    }

    Process {
        id: codexProc
        command: ["/usr/bin/python3", Quickshell.shellDir + "/tools/assistant-usage.py", "codex"]
        stdout: StdioCollector { id: codexOut }
        onExited: code => {
            try {
                if (code !== 0)
                    throw new Error("exit " + code);
                root.setProviderState("codex", JSON.parse(codexOut.text), false);
            } catch (e) {
                root.setProviderState("codex", null, true);
            }
        }
    }

    Process {
        id: claudeProc
        command: ["/usr/bin/python3", Quickshell.shellDir + "/tools/assistant-usage.py", "claude"]
        stdout: StdioCollector { id: claudeOut }
        onExited: code => {
            try {
                if (code !== 0)
                    throw new Error("exit " + code);
                root.setProviderState("claude", JSON.parse(claudeOut.text), false);
            } catch (e) {
                root.setProviderState("claude", null, true);
            }
        }
    }

    Timer {
        interval: 60000
        repeat: true
        running: root.active && root.visible
        onTriggered: root.refreshAll()
    }

    Component.onCompleted: {
        if (root.active)
            root.refreshAll();
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.round(Theme.radiusWidget * root.s)
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.72)
        border.width: 1
        border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.14)

        ColumnLayout {
            id: cardContent
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: Math.round(18 * root.s)
            }
            spacing: Math.round(14 * root.s)

            // Header
            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: Visage.Language.text("AI Лимиты")
                    color: root.ink
                    font.family: Theme.font
                    font.pixelSize: Math.round(15 * root.s)
                    font.weight: Font.DemiBold
                }

                Item {
                    implicitWidth: Math.round(24 * root.s)
                    implicitHeight: Math.round(24 * root.s)

                    Text {
                        anchors.centerIn: parent
                        text: "↻"
                        color: refreshArea.containsMouse ? root.ink : root.inkDim
                        font.pixelSize: Math.round(15 * root.s)
                    }

                    MouseArea {
                        id: refreshArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refreshAll()
                    }
                }
            }

            // Provider rows
            Repeater {
                model: root.providers
                delegate: ColumnLayout {
                    id: section
                    required property int index
                    required property var modelData
                    readonly property var st: root.states[modelData.id] ?? { data: null, error: false }
                    readonly property var limits: st.data?.limits ?? []
                    readonly property string plan: st.data?.plan ?? ""
                    readonly property bool hasTokens: !!st.data?.available && (st.data?.tokens ?? 0) > 0
                    Layout.fillWidth: true
                    spacing: Math.round(6 * root.s)

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        visible: section.index > 0
                        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.10)
                    }

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: section.index > 0 ? Math.round(2 * root.s) : 0
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * root.s)

                        Text {
                            text: section.modelData.name
                            color: root.ink
                            font.family: Theme.font
                            font.pixelSize: Math.round(13 * root.s)
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            visible: section.plan.length > 0
                            radius: Math.round(4 * root.s)
                            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.10)
                            implicitWidth: planText.implicitWidth + Math.round(10 * root.s)
                            implicitHeight: planText.implicitHeight + Math.round(2 * root.s)

                            Text {
                                id: planText
                                anchors.centerIn: parent
                                text: section.plan.toUpperCase()
                                color: root.inkDim
                                font.family: Theme.mono
                                font.pixelSize: Math.round(9 * root.s)
                                font.weight: Font.Medium
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            visible: section.hasTokens
                            text: root.formatTokens(section.st.data?.tokens) + " tok"
                            color: root.inkDim
                            font.family: Theme.mono
                            font.pixelSize: Math.round(10 * root.s)
                        }
                    }

                    Repeater {
                        model: section.limits
                        delegate: ColumnLayout {
                            id: meter
                            required property var modelData
                            readonly property real remaining: Math.max(0, Math.min(100, modelData.remaining ?? 0))
                            readonly property string resetText: root.formatReset(modelData.resets_at)
                            Layout.fillWidth: true
                            spacing: Math.round(3 * root.s)

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    Layout.fillWidth: true
                                    text: root.windowLabel(meter.modelData.minutes)
                                        + (meter.resetText ? " · " + Visage.Language.text("до ") + meter.resetText : "")
                                    color: root.inkDim
                                    font.family: Theme.font
                                    font.pixelSize: Math.round(11 * root.s)
                                }

                                Text {
                                    text: Math.round(meter.remaining) + "%"
                                    color: meter.remaining <= 10 ? root.warn : root.ink
                                    font.family: Theme.mono
                                    font.pixelSize: Math.round(11 * root.s)
                                    font.weight: Font.Medium
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: Math.max(3, Math.round(6 * root.s))
                                radius: implicitHeight / 2
                                color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.14)

                                Rectangle {
                                    width: parent.width * meter.remaining / 100
                                    height: parent.height
                                    radius: Math.min(height, width) / 2
                                    color: meter.remaining <= 10 ? root.warn : root.accent
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: !section.limits.length
                        text: section.st.error ? Visage.Language.text("Ошибка чтения данных")
                            : !section.st.data ? Visage.Language.text("Загрузка…")
                            : Visage.Language.text("Нет данных о лимитах")
                        color: root.inkDim
                        font.family: Theme.font
                        font.pixelSize: Math.round(11 * root.s)
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}
