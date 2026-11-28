import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core.theme

Rectangle {
    id: root

    required property string label
    required property string symbol
    readonly property string levelText: percent < 0 ? "—" : percent + "%"
    property int percent: -1
    property string error: ""
    signal adjust(int steps)

    implicitWidth: contents.implicitWidth + 14
    implicitHeight: 28
    radius: Theme.radius.full
    color: hover.hovered && percent >= 0 ? Theme.accentContainer : Theme.surfaceVariant

    Accessible.name: label + " " + levelText
    Accessible.description: error

    HoverHandler { id: hover }
    WheelSteps {
        enabled: root.percent >= 0
        onStepped: steps => root.adjust(steps)
    }

    RowLayout {
        id: contents
        anchors.centerIn: parent
        spacing: 5

        ShellIcon {
            name: root.symbol
            size: 16
            color: root.percent < 0 ? Theme.textDisabled : hover.hovered ? Theme.onAccentContainer : Theme.textSecondary
        }

        Text {
            text: root.levelText
            color: root.percent < 0 ? Theme.textDisabled : hover.hovered ? Theme.onAccentContainer : Theme.textPrimary
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSize.sm
            font.weight: Font.Medium
        }
    }
}
