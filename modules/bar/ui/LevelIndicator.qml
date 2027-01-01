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
    property int itemHeight: 28
    property int iconSize: 16
    property int fontSize: Theme.fontSize.sm
    property int horizontalPadding: 7
    signal adjust(int steps)

    implicitWidth: contents.implicitWidth + horizontalPadding * 2
    implicitHeight: itemHeight
    radius: Theme.radius.full
    color: hover.hovered && percent >= 0 ? Theme.accentContainer : (Theme.barItemPills ? Theme.surfaceVariant : "transparent")
    Behavior on color { ColorAnimation { duration: Theme.duration.fast } }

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
        spacing: root.itemHeight <= 22 ? 3 : 5

        ShellIcon {
            name: root.symbol
            size: root.iconSize
            color: root.percent < 0 ? Theme.textDisabled : hover.hovered ? Theme.onAccentContainer : Theme.textSecondary
        }

        Text {
            text: root.levelText
            color: root.percent < 0 ? Theme.textDisabled : hover.hovered ? Theme.onAccentContainer : Theme.textPrimary
            font.family: Theme.fontMono
            font.pixelSize: root.fontSize
            font.weight: Font.Medium
        }
    }
}
