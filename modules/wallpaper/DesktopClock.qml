import QtQuick
import Quickshell
import qs.components
import qs.core.config
import qs.core.theme

Item {
    id: root

    required property real digitSize
    readonly property var locale: Qt.locale(Language.code)
    implicitWidth: design.item?.naturalWidth ?? 0
    implicitHeight: design.item?.implicitHeight ?? 0

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Loader {
        id: design
        anchors.fill: parent
        sourceComponent: Theme.visageStyle ? visageClock : dialClockDesign
    }

    Component {
        id: dialClockDesign
        Item {
            readonly property real naturalWidth: implicitHeight
            implicitHeight: Math.round(root.digitSize * 1.85)

            DialClock {
                id: dial
                width: Math.min(parent.width, parent.height) * 0.90
                height: width
                anchors.centerIn: parent
                now: clock.date
            }

            Rectangle {
                anchors.right: dial.right
                anchors.bottom: dial.bottom
                width: day.implicitWidth + Math.max(10, root.digitSize * 0.36)
                height: day.implicitHeight + Math.max(6, root.digitSize * 0.14)
                radius: height / 2
                color: Theme.surface
                border.width: Theme.borderWidth
                border.color: Theme.border
                Text {
                    id: day
                    anchors.centerIn: parent
                    text: clock.date.toLocaleDateString(root.locale, "d MMM")
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Math.max(9, root.digitSize * 0.23))
                    font.weight: Font.DemiBold
                    color: Theme.textPrimary
                }
            }
        }
    }

    Component {
        id: visageClock
        Text {
            id: display
            readonly property real naturalWidth: Math.ceil(measure.advanceWidth)
            TextMetrics {
                id: measure
                text: display.text
                font.family: display.font.family
                font.pixelSize: root.digitSize
                font.weight: display.font.weight
            }

            text: clock.date.toLocaleTimeString(root.locale, "HH:mm") + "  —  "
                + clock.date.toLocaleDateString(root.locale, "dd/MM")
            color: "#F7E3CC"
            style: Text.Outline
            styleColor: "#7A190F0D"
            font.family: Theme.fontFamily
            font.pixelSize: Math.max(1, Math.floor(root.digitSize * Math.min(1, width / Math.max(1, naturalWidth))))
            font.weight: Font.DemiBold
            verticalAlignment: Text.AlignVCenter
        }
    }
}
