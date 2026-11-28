pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.core.config
import qs.core.services
import qs.core.theme

Rectangle {
    id: root
    property bool compact: false
    readonly property bool amaterasuCard: compact && Theme.amaterasu
    readonly property var sample: SystemVitals.latest
    readonly property color headingColor: compact ? "#F2E1CD" : Theme.textPrimary
    readonly property color detailColor: compact ? "#D0B7A9" : Theme.textSecondary
    readonly property color traceColor: compact ? "#E1AAA2" : Theme.primary

    implicitHeight: panel.implicitHeight + 24
    radius: amaterasuCard ? Theme.radius.sm : Theme.radius.md
    color: compact ? "#E621191A" : Theme.surfaceVariant
    border.color: compact ? "#8A6353" : Theme.border
    border.width: Theme.borderWidth

    Component.onCompleted: SystemVitals.watch(root, visible)
    Component.onDestruction: SystemVitals.watch(root, false)
    onVisibleChanged: SystemVitals.watch(root, visible)

    component Reading: ColumnLayout {
        id: reading
        required property string label
        required property string value
        property var history: []
        property real level: -1
        spacing: 2
        Layout.fillWidth: true

        Text {
            text: reading.label
            color: root.detailColor
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSize.xs
        }
        Text {
            Layout.fillWidth: true
            text: reading.value
            color: root.headingColor
            font.family: Theme.fontMono
            font.pixelSize: root.compact ? Theme.fontSize.md : Theme.fontSize.xl
            elide: Text.ElideRight
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 3
            implicitHeight: 4
            visible: root.amaterasuCard && reading.level >= 0
            radius: 1
            color: "#664F45"

            Rectangle {
                width: parent.width * Math.min(100, Math.max(0, reading.level)) / 100
                height: parent.height
                radius: parent.radius
                color: root.traceColor
            }
        }

        VitalsTrace {
            Layout.fillWidth: true
            visible: !root.amaterasuCard && reading.history.length > 1
            samples: reading.history
            ink: root.traceColor
            implicitHeight: root.compact ? 18 : 25
        }
    }

    ColumnLayout {
        id: panel
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: Theme.spacing.sm

        Text {
            text: root.amaterasuCard ? "稼働状況" : Language.text("Состояние системы")
            Accessible.name: Language.text("Состояние системы")
            color: root.headingColor
            font.family: root.amaterasuCard ? "Noto Sans CJK JP" : Theme.headingFamily
            font.pixelSize: root.compact ? Theme.fontSize.lg : Theme.fontSize.xxl
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.lg
            Reading {
                label: "CPU"
                value: root.sample?.cpu == null ? "—" : root.sample.cpu + "%"
                history: SystemVitals.cpuHistory
                level: root.sample?.cpu ?? -1
            }
            Reading {
                label: "RAM"
                value: root.sample ? root.sample.memory + "%" : "—"
                history: SystemVitals.memoryHistory
                level: root.sample?.memory ?? -1
            }
            Reading {
                visible: !root.compact && (root.sample?.down != null || root.sample?.up != null)
                label: Language.text("Сеть")
                value: "↓ " + SystemVitals.speed(root.sample?.down) + "   ↑ " + SystemVitals.speed(root.sample?.up)
            }
        }

        Text {
            Layout.fillWidth: true
            visible: !!root.sample
            wrapMode: Text.Wrap
            text: [root.sample?.cpuTemp != null ? "CPU " + Math.round(root.sample.cpuTemp) + " °C" : "",
                root.sample?.gpuTemp != null ? "GPU " + Math.round(root.sample.gpuTemp) + " °C" : "",
                root.compact && root.sample?.down != null ? "↓ " + SystemVitals.speed(root.sample.down) : "",
                root.compact ? "" : Language.text("Время работы") + " " + SystemVitals.uptime(root.sample?.uptime)]
                .filter(Boolean).join("  ·  ")
            color: root.detailColor
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSize.xs
        }
    }
}
